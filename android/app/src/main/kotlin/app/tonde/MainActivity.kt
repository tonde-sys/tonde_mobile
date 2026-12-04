package app.tonde

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Activité hôte de Flutter, plus le pont vers le widget d'écran d'accueil.
 *
 * Le pont est un simple [MethodChannel] plutôt qu'un greffon tiers : il tient
 * en trente lignes, il n'ajoute aucune dépendance à maintenir, et il écrit
 * exactement dans le fichier de préférences que lit [TondeWidgetProvider]. Un
 * paquet générique écrirait dans son propre fichier et il faudrait de toute
 * façon adapter le fournisseur côté natif.
 *
 * Aucun de ces appels n'est critique : si le canal échoue, l'application
 * continue normalement et seul le widget reste en retard.
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "app.tonde/home_widget"

        /**
         * Mode sonore du téléphone.
         *
         * Flutter n'expose pas le mode sonnerie : sans ce canal, la sonnerie
         * d'appel retentirait dans un téléphone mis en silencieux.
         */
        private const val AUDIO_CHANNEL = "app.tonde/audio_mode"

        /**
         * Motif d'appel : trois impulsions longues séparées de courtes pauses.
         *
         * Identique à celui du canal de notification, pour qu'un client qui
         * reçoit l'alerte application ouverte puis verrouillée reconnaisse le
         * même signal.
         */
        private val DEFAULT_VIBRATION = longArrayOf(0, 400, 220, 400, 220, 400)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        val values = call.arguments as? Map<*, *>
                        if (values == null) {
                            result.error(
                                "bad_arguments",
                                "update attend une map de valeurs.",
                                null
                            )
                        } else {
                            TondeWidgetProvider.applyState(this, values)
                            result.success(null)
                        }
                    }

                    "clear" -> {
                        TondeWidgetProvider.clearState(this)
                        result.success(null)
                    }

                    // Le widget est-il déjà posé sur un écran d'accueil ?
                    // Sans cette question, l'application repropose sans fin de
                    // l'ajouter à quelqu'un qui l'a déjà fait — et le client
                    // croit que l'ajout n'a pas fonctionné.
                    "isPlaced" -> result.success(isPlaced())

                    // Android 8.0 est la première version où le lanceur peut
                    // épingler un widget depuis l'application. En dessous, il
                    // faut passer par le sélecteur d'écran d'accueil, et
                    // l'écran de réglages masque alors le bouton.
                    "isPinSupported" -> result.success(isPinSupported())

                    "requestPin" -> result.success(requestPin())

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // "silent" | "vibrate" | "normal"
                    "ringerMode" -> result.success(ringerMode())
                    // Motif en millisecondes : [attente, vibre, pause, vibre…].
                    // Sans argument, le motif d'appel par défaut est utilisé.
                    "vibrate" -> {
                        val pattern = (call.arguments as? Map<*, *>)
                            ?.get("pattern") as? List<*>
                        vibrate(pattern)
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun ringerMode(): String {
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return when (audio.ringerMode) {
            AudioManager.RINGER_MODE_SILENT -> "silent"
            AudioManager.RINGER_MODE_VIBRATE -> "vibrate"
            else -> "normal"
        }
    }

    /**
     * Fait vibrer l'appareil au rythme du motif d'appel.
     *
     * `HapticFeedback` de Flutter ne déclenche que le retour haptique de
     * l'interface : sur la plupart des téléphones il est inaudible en poche, et
     * il ne fonctionne pas du tout en mode vibreur — précisément le cas d'usage
     * d'un client qui attend son tour. On passe donc par le vibreur système.
     *
     * Le mode silencieux est respecté : un téléphone mis en silencieux l'a été
     * volontairement. Le mode vibreur, lui, est une demande explicite de
     * vibration — c'est celui qu'on sert.
     */
    @Suppress("DEPRECATION")
    private fun vibrate(pattern: List<*>?) {
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (audio.ringerMode == AudioManager.RINGER_MODE_SILENT) {
            return
        }

        val timings = (pattern?.mapNotNull { (it as? Number)?.toLong() })
            ?.takeIf { it.size >= 2 }
            ?.toLongArray()
            ?: DEFAULT_VIBRATION

        val vibrator: Vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            manager.defaultVibrator
        } else {
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        if (!vibrator.hasVibrator()) {
            return
        }

        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(timings, -1), attributes)
        } else {
            vibrator.vibrate(timings, -1)
        }
    }

    /**
     * Vrai si au moins une instance du widget est posée sur un écran d'accueil.
     *
     * `getAppWidgetIds` est la seule source fiable : un drapeau enregistré au
     * moment de l'épinglage mentirait dès que le client retire le widget à la
     * main, et un drapeau posé à l'acceptation mentirait aussi s'il annule la
     * boîte de dialogue du lanceur. Ici on interroge l'état réel du lanceur.
     */
    private fun isPlaced(): Boolean {
        val manager = AppWidgetManager.getInstance(this)
        return manager.getAppWidgetIds(
            ComponentName(this, TondeWidgetProvider::class.java)
        ).isNotEmpty()
    }

    private fun isPinSupported(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return false
        }
        val manager = AppWidgetManager.getInstance(this)
        return manager.isRequestPinAppWidgetSupported
    }

    private fun requestPin(): Boolean {
        if (!isPinSupported()) {
            return false
        }
        val manager = AppWidgetManager.getInstance(this)
        val provider = ComponentName(this, TondeWidgetProvider::class.java)
        // Pas de callback : l'utilisateur peut refuser dans la boîte de
        // dialogue du lanceur, et ce refus n'est pas une erreur à signaler.
        return manager.requestPinAppWidget(provider, null, null)
    }
}
