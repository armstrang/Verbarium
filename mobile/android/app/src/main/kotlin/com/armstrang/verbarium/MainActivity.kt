package com.armstrang.verbarium

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.media.SoundPool
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import androidx.core.content.ContextCompat
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.io.File
import java.util.Locale

/**
 * The Android side of Verbarium, on the method channel "verbarium/native": the app's files folder, the system
 * splash hand-over, offline speech (TTS + on-device STT + temporary Shadowing recorder) and sound.
 */
class MainActivity : FlutterActivity() {
    private val main = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null
    private var donate: Donate? = null

    /** the phone's own text-to-speech, started at the first word spoken: offline with the voices installed */
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var ttsWaiting: Triple<String, String, Float>? = null
    private var pendingSpeakResult: MethodChannel.Result? = null

    /** offline speech recognition + shadowing fallback (never uses network) */
    private var recognizer: SpeechRecognizer? = null
    private var recorder: MediaRecorder? = null
    private var shadowPlayer: MediaPlayer? = null
    private var pendingSttLang: String? = null
    private var pendingSttResult: MethodChannel.Result? = null
    private var pendingRecResult: MethodChannel.Result? = null

    private fun say(text: String, tag: String, rate: Float = 1.0f, callback: MethodChannel.Result? = null): String? {
        stopShadowPlay()
        val safeRate = rate.coerceIn(0.5f, 1.5f)
        val t = tts
        if (t == null) {
            pendingSpeakResult?.success("starting")
            pendingSpeakResult = callback
            ttsWaiting = Triple(text, tag, safeRate)
            tts = TextToSpeech(this) { status ->
                ttsReady = status == TextToSpeech.SUCCESS
                main.post {
                    val w = ttsWaiting
                    val cb = pendingSpeakResult
                    ttsWaiting = null
                    pendingSpeakResult = null
                    if (ttsReady && w != null) {
                        val res = say(w.first, w.second, w.third) ?: "nolang"
                        cb?.success(res)
                    } else {
                        cb?.success("nolang")
                    }
                }
            }
            return if (callback != null) null else "starting"
        }
        if (!ttsReady) {
            pendingSpeakResult?.success("starting")
            pendingSpeakResult = callback
            ttsWaiting = Triple(text, tag, safeRate)
            return if (callback != null) null else "starting"
        }
        val ok = t.setLanguage(Locale.forLanguageTag(tag))
        val out = if (ok == TextToSpeech.LANG_MISSING_DATA || ok == TextToSpeech.LANG_NOT_SUPPORTED) {
            "nolang"
        } else {
            t.setSpeechRate(safeRate)
            t.speak(text, TextToSpeech.QUEUE_FLUSH, null, "verbarium")
            "ok"
        }
        callback?.success(out)
        return out
    }

    private fun hasRecordPermission(): Boolean =
        ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    private fun sttCapability(): String {
        if (Build.VERSION.SDK_INT >= 33 && SpeechRecognizer.isOnDeviceRecognitionAvailable(this)) {
            return "ondevice"
        }
        if (SpeechRecognizer.isRecognitionAvailable(this)) {
            return "offline_legacy"
        }
        return "shadow_only"
    }

    private fun emitStt(type: String, extra: Map<String, Any?> = emptyMap()) {
        val payload = HashMap<String, Any?>()
        payload["type"] = type
        payload.putAll(extra)
        main.post { channel?.invokeMethod("sttEvent", payload) }
    }

    private fun startSttNow(lang: String): String {
        stopStt()
        val sr = try {
            if (Build.VERSION.SDK_INT >= 33 && SpeechRecognizer.isOnDeviceRecognitionAvailable(this)) {
                SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
            } else if (SpeechRecognizer.isRecognitionAvailable(this)) {
                SpeechRecognizer.createSpeechRecognizer(this)
            } else {
                null
            }
        } catch (_: Exception) {
            null
        } ?: return "unavailable"

        sr.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) = emitStt("ready")
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(rmsdB: Float) {
                val level = ((rmsdB + 2f) / 12f).coerceIn(0f, 1f).toDouble()
                emitStt("rms", mapOf("rms" to level))
            }
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onError(error: Int) {
                emitStt("error", mapOf("code" to error))
            }
            override fun onResults(results: Bundle?) {
                val list = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION) ?: arrayListOf()
                emitStt("final", mapOf("text" to (list.firstOrNull() ?: ""), "candidates" to list.toList()))
            }
            override fun onPartialResults(partialResults: Bundle?) {
                val list = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION) ?: arrayListOf()
                emitStt("partial", mapOf("text" to (list.firstOrNull() ?: ""), "candidates" to list.toList()))
            }
            override fun onEvent(eventType: Int, params: Bundle?) {}
        })

        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, lang)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 5)
            putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, packageName)
        }
        recognizer = sr
        sr.startListening(intent)
        return "ok"
    }

    private fun stopStt() {
        try {
            recognizer?.stopListening()
            recognizer?.destroy()
        } catch (_: Exception) {
        }
        recognizer = null
    }

    private fun shadowFile(): File = File(cacheDir, "guild_shadow.m4a")

    private fun startShadowRecordNow(): Boolean {
        stopShadowRecord()
        stopShadowPlay()
        val out = shadowFile()
        if (out.exists()) out.delete()
        return try {
            val rec = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(this)
            else @Suppress("DEPRECATION") MediaRecorder()
            rec.setAudioSource(MediaRecorder.AudioSource.MIC)
            rec.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            rec.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            rec.setOutputFile(out.absolutePath)
            rec.prepare()
            rec.start()
            recorder = rec
            true
        } catch (_: Exception) {
            recorder = null
            false
        }
    }

    private fun stopShadowRecord(): Boolean {
        val r = recorder ?: return false
        recorder = null
        return try {
            r.stop()
            r.release()
            true
        } catch (_: Exception) {
            try {
                r.release()
            } catch (_: Exception) {
            }
            false
        }
    }

    private fun playShadowRecord(): Boolean {
        try {
            tts?.stop()
        } catch (_: Exception) {
        }
        stopShadowPlay()
        val f = shadowFile()
        if (!f.exists() || f.length() == 0L) return false
        return try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
            mp.setDataSource(f.absolutePath)
            mp.setOnCompletionListener {
                try {
                    it.release()
                } catch (_: Exception) {
                }
                if (shadowPlayer === it) shadowPlayer = null
            }
            mp.prepare()
            mp.start()
            shadowPlayer = mp
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun stopShadowPlay() {
        try {
            shadowPlayer?.stop()
            shadowPlayer?.release()
        } catch (_: Exception) {
        }
        shadowPlayer = null
    }

    private fun clearShadowRecord() {
        stopShadowRecord()
        stopShadowPlay()
        try {
            val f = shadowFile()
            if (f.exists()) f.delete()
        } catch (_: Exception) {
        }
    }

    /** Google Play Billing only starts when the support page is opened, and ends when it is left: the internet
     *  permission that Billing brings is used for nothing else */
    private fun don(): Donate = donate ?: Donate(this).also { donate = it }

    /** installed from the Play Store? Read on the phone, no network */
    private fun fromPlay(): Boolean = try {
        val who = if (Build.VERSION.SDK_INT >= 30) packageManager.getInstallSourceInfo(packageName).installingPackageName
        else @Suppress("DEPRECATION") packageManager.getInstallerPackageName(packageName)
        who == "com.android.vending"
    } catch (e: Exception) {
        false
    }

    // Cadangan: the system's file picker, answered in onActivityResult
    private var saveText: String? = null
    private var saveResult: MethodChannel.Result? = null
    private var openResult: MethodChannel.Result? = null

    @Volatile private var ready = false
    private var startedAt = 0L

    private var music: MediaPlayer? = null
    private var musicTrack = ""
    private var wantedTrack = "m0"
    private var musicWanted = false
    private var musicVolume = 0.5f
    private var pool: SoundPool? = null
    private val loaded = HashMap<String, Int>()

    // direct references, so the resource shrinker keeps every sound
    private val effects = mapOf(
        "quill" to R.raw.quill,
        "seal" to R.raw.seal,
        "wrong" to R.raw.wrong,
        "page" to R.raw.page,
        "tap" to R.raw.tap,
        "rise" to R.raw.rise,
        "fanfare" to R.raw.fanfare,
        "hit" to R.raw.hit,
        "crit" to R.raw.crit,
        "hurt" to R.raw.hurt,
        "levelup" to R.raw.levelup,
        "victory" to R.raw.victory,
        "defeat" to R.raw.defeat,
        "tap_p" to R.raw.tap_p,
        "tap_0" to R.raw.tap_0,
        "tap_1" to R.raw.tap_1,
        "tap_2" to R.raw.tap_2,
        "tap_3" to R.raw.tap_3,
        "hit_p" to R.raw.hit_p,
        "hit_0" to R.raw.hit_0,
        "hit_1" to R.raw.hit_1,
        "hit_2" to R.raw.hit_2,
        "hit_3" to R.raw.hit_3,
        "hitx_0" to R.raw.hitx_0,
        "hitx_1" to R.raw.hitx_1,
        "hitx_2" to R.raw.hitx_2,
        "hitx_3" to R.raw.hitx_3,
        // the kingdoms' arms coming alive (ui/crest.dart)
        "crest_en" to R.raw.crest_en,
        "crest_de" to R.raw.crest_de,
        "crest_es" to R.raw.crest_es,
        "crest_fr" to R.raw.crest_fr,
        "crest_pt" to R.raw.crest_pt,
    )

    // one tune per title, and one for fights
    private val tracks = mapOf(
        "m0" to R.raw.m0,
        "m1" to R.raw.m1,
        "m2" to R.raw.m2,
        "m3" to R.raw.m3,
        "m4" to R.raw.m4,
        "m5" to R.raw.m5,
        "m6" to R.raw.m6,
        "battle" to R.raw.battle,
    )

    override fun onCreate(savedInstanceState: Bundle?) {
        startedAt = SystemClock.uptimeMillis()
        installSplashScreen().apply {
            setKeepOnScreenCondition { !ready && SystemClock.uptimeMillis() - startedAt < 2500 }
            setOnExitAnimationListener { v ->
                v.view.animate().alpha(0f).setDuration(150).withEndAction { v.remove() }.start()
            }
        }
        super.onCreate(savedInstanceState)
        startPool()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "verbarium/native")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "filesDir" -> result.success(filesDir.absolutePath)
                "ready" -> { ready = true; result.success(null) }
                "sfx" -> {
                    val name = call.argument<String>("name") ?: ""
                    val vol = (call.argument<Double>("volume") ?: 1.0).toFloat().coerceIn(0f, 1f)
                    val id = loaded[name]
                    if (id != null) pool?.play(id, vol, vol, 1, 0, 1f)
                    result.success(null)
                }
                "music" -> {
                    musicWanted = call.argument<Boolean>("on") ?: false
                    musicVolume = (call.argument<Double>("volume") ?: 0.5).toFloat().coerceIn(0f, 1f)
                    wantedTrack = call.argument<String>("track") ?: "m0"
                    applyMusic()
                    result.success(null)
                }
                "openUrl" -> {
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.arguments as String)))
                    } catch (_: ActivityNotFoundException) {
                    }
                    result.success(null)
                }
                "donProducts" -> {
                    val a = JSONArray(call.arguments as String)
                    don().products((0 until a.length()).map { a.getString(it) }) { main.post { result.success(it) } }
                }
                "donBuy" -> don().buy(call.arguments as String) { main.post { result.success(it) } }
                "donEnd" -> {
                    donate?.end()
                    donate = null
                    result.success(null)
                }
                "fromPlay" -> result.success(fromPlay())
                // the wallpaper's three main colours for the widget's preview in Settings (WidgetStylePage)
                "wallpaperColors" -> result.success(Glass.wallpaperColors(this))
                "speak" -> {
                    val text = call.argument<String>("text") ?: ""
                    val lang = call.argument<String>("lang") ?: "en-US"
                    val rate = (call.argument<Double>("rate") ?: 1.0).toFloat()
                    say(text, lang, rate, callback = result)
                }
                "speakStop" -> {
                    try {
                        tts?.stop()
                    } catch (_: Exception) {
                    }
                    result.success(null)
                }
                "sttCapability" -> result.success(sttCapability())
                "sttStart" -> {
                    val lang = call.argument<String>("lang") ?: "en-US"
                    if (hasRecordPermission()) {
                        result.success(startSttNow(lang))
                    } else {
                        pendingSttResult?.success("denied")
                        pendingSttLang = lang
                        pendingSttResult = result
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQ_AUDIO_STT)
                    }
                }
                "sttStop" -> {
                    stopStt()
                    result.success(null)
                }
                "recStart" -> {
                    if (hasRecordPermission()) {
                        result.success(startShadowRecordNow())
                    } else {
                        pendingRecResult?.success(false)
                        pendingRecResult = result
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQ_AUDIO_REC)
                    }
                }
                "recStop" -> result.success(stopShadowRecord())
                "recPlay" -> result.success(playShadowRecord())
                "recClear" -> {
                    clearShadowRecord()
                    result.success(null)
                }
                "widgetRefresh" -> {
                    PracticeWidget.refresh(this)
                    result.success(null)
                }
                "backupSave" -> {
                    saveResult?.success("cancel")
                    saveText = call.argument<String>("text") ?: ""
                    saveResult = result
                    val i = Intent(Intent.ACTION_CREATE_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("application/json")
                        .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name") ?: "verbarium.json")
                    try {
                        startActivityForResult(i, REQ_SAVE)
                    } catch (_: ActivityNotFoundException) {
                        saveResult = null
                        result.success("error")
                    }
                }
                "backupOpen" -> {
                    openResult?.success(null)
                    openResult = result
                    val i = Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("*/*")
                    try {
                        startActivityForResult(i, REQ_OPEN)
                    } catch (_: ActivityNotFoundException) {
                        openResult = null
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        when (requestCode) {
            REQ_AUDIO_STT -> {
                val res = pendingSttResult ?: return
                val lang = pendingSttLang ?: "en-US"
                pendingSttResult = null
                pendingSttLang = null
                res.success(if (granted) startSttNow(lang) else "denied")
            }
            REQ_AUDIO_REC -> {
                val res = pendingRecResult ?: return
                pendingRecResult = null
                res.success(if (granted) startShadowRecordNow() else false)
            }
        }
    }

    @Deprecated("startActivityForResult is enough here: two plain requests, no fragments")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val uri = data?.data
        when (requestCode) {
            REQ_SAVE -> {
                val r = saveResult ?: return
                saveResult = null
                val text = saveText ?: ""
                saveText = null
                if (resultCode != Activity.RESULT_OK || uri == null) return r.success("cancel")
                try {
                    contentResolver.openOutputStream(uri, "wt")?.use { it.write(text.toByteArray(Charsets.UTF_8)) }
                        ?: return r.success("error")
                    r.success("ok")
                } catch (e: Exception) {
                    r.success("error")
                }
            }
            REQ_OPEN -> {
                val r = openResult ?: return
                openResult = null
                if (resultCode != Activity.RESULT_OK || uri == null) return r.success(null)
                try {
                    val text = contentResolver.openInputStream(uri)?.use { s ->
                        val bytes = s.readBytes()
                        if (bytes.size > MAX_BACKUP) null else String(bytes, Charsets.UTF_8)
                    }
                    r.success(text)
                } catch (e: Exception) {
                    r.success(null)
                }
            }
        }
    }

    private fun startPool() {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val p = SoundPool.Builder().setMaxStreams(6).setAudioAttributes(attrs).build()
        for ((name, res) in effects) loaded[name] = p.load(this, res, 1)
        pool = p
    }

    private fun applyMusic() {
        if (!musicWanted) {
            music?.let { if (it.isPlaying) it.pause() }
            return
        }
        var m = music
        if (m == null || musicTrack != wantedTrack) {
            m?.release()
            music = null
            val res = tracks[wantedTrack] ?: R.raw.m0
            m = MediaPlayer.create(this, res) ?: return
            m.isLooping = true
            music = m
            musicTrack = wantedTrack
        }
        m.setVolume(musicVolume, musicVolume)
        if (!m.isPlaying) m.start()
    }

    override fun onPause() {
        super.onPause()
        stopStt()
        stopShadowRecord()
        music?.let { if (it.isPlaying) it.pause() }
    }

    override fun onResume() {
        super.onResume()
        if (musicWanted) applyMusic()
    }

    override fun onDestroy() {
        pendingSpeakResult?.success(null)
        pendingSpeakResult = null
        ttsWaiting = null
        pendingSttResult?.success("denied")
        pendingSttResult = null
        pendingSttLang = null
        pendingRecResult?.success(false)
        pendingRecResult = null
        stopStt()
        clearShadowRecord()
        tts?.shutdown()
        tts = null
        donate?.end()
        donate = null
        music?.release()
        music = null
        pool?.release()
        pool = null
        super.onDestroy()
    }

    companion object {
        private const val REQ_SAVE = 4101
        private const val REQ_OPEN = 4102
        private const val REQ_AUDIO_STT = 4103
        private const val REQ_AUDIO_REC = 4104
        private const val MAX_BACKUP = 32 * 1024 * 1024
    }
}
