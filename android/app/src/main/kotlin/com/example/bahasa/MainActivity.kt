package com.example.bahasa

import android.media.*
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteOrder
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val ui = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null

    private var playbackId: Int? = null
    private var voiceChannel: MethodChannel? = null

    private fun finishPlayback(event: String) {
        val current = player
        player = null
        current?.release()
        playbackId?.let { voiceChannel?.invokeMethod(event, it) }
        playbackId = null
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        voiceChannel = MethodChannel(engine.dartExecutor.binaryMessenger, "basa/voice")
        voiceChannel!!.setMethodCallHandler { call, result ->
            if (call.method == "stop" || call.method == "play") {
                finishPlayback("stopped")
                if (call.method == "stop") {
                    result.success(null)
                    return@setMethodCallHandler
                }
                try {
                    val next = MediaPlayer()
                    player = next
                    playbackId = call.argument<Int>("session")
                    next.setDataSource(call.argument<String>("path")!!)
                    next.setOnCompletionListener { if (player === it) finishPlayback("completed") }
                    next.setOnErrorListener { source, _, _ ->
                        if (player === source) finishPlayback("failed")
                        true
                    }
                    next.prepare()
                    next.start()
                    voiceChannel?.invokeMethod("started", playbackId)
                    result.success(null)
                } catch (_: Exception) {
                    finishPlayback("failed")
                    result.error("play", null, null)
                }
                return@setMethodCallHandler
            }
            worker.execute {
                try {
                    val path = call.argument<String>("path")!!
                    val value: Any = when (call.method) {
                        "space" -> File(path).usableSpace
                        "encode" -> {
                            encode(path, call.argument<FloatArray>("pcm")!!, call.argument<Int>("rate")!!)
                            validate(path)
                        }
                        "validate" -> validate(path)
                        else -> error("Unsupported")
                    }
                    ui.post { result.success(value) }
                } catch (_: Exception) { ui.post { result.error("audio", null, null) } }
            }
        }
    }

    override fun onPause() {
        finishPlayback("stopped")
        super.onPause()
    }

    override fun onDestroy() {
        finishPlayback("stopped")
        voiceChannel = null
        worker.shutdown()
        super.onDestroy()
    }

    private fun validate(path: String): Boolean {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(path)
            require(extractor.trackCount == 1)
            val fmt = extractor.getTrackFormat(0)
            require(fmt.getString(MediaFormat.KEY_MIME) == MediaFormat.MIMETYPE_AUDIO_AAC)
            require(fmt.getLong(MediaFormat.KEY_DURATION) in 1..30_000_000L)
            require(fmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT) == 1)
            require(fmt.getInteger(MediaFormat.KEY_SAMPLE_RATE) in 8000..48000)
            extractor.selectTrack(0)
            val decoder = MediaCodec.createDecoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
            try {
                decoder.configure(fmt, null, null, 0)
                decoder.start()
                val info = MediaCodec.BufferInfo()
                var ended = false
                var bytes = 0
                var idle = 0
                while (idle++ < 100) {
                    if (!ended) {
                        val i = decoder.dequeueInputBuffer(5000)
                        if (i >= 0) {
                            val count = extractor.readSampleData(decoder.getInputBuffer(i)!!, 0)
                            ended = count < 0
                            decoder.queueInputBuffer(i, 0, maxOf(0,count), maxOf(0L,extractor.sampleTime),
                                if (ended) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0)
                            if (!ended) extractor.advance()
                        }
                    }
                    val index = decoder.dequeueOutputBuffer(info, 5000)
                    if (index >= 0) {
                        idle = 0
                        bytes += info.size
                        require(bytes <= 3_000_000)
                        decoder.releaseOutputBuffer(index,false)
                        if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return bytes > 0
                    }
                }
                return false
            } finally { decoder.release() }
        } finally { extractor.release() }
    }

    private fun encode(path: String, samples: FloatArray, rate: Int) {
        require(rate in 8000..48000 && samples.size in 1..rate*29)
        val mime = MediaFormat.MIMETYPE_AUDIO_AAC
        val fmt = MediaFormat.createAudioFormat(mime, rate, 1).apply {
            setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
            setInteger(MediaFormat.KEY_BIT_RATE, 48000)
        }
        val codec = MediaCodec.createEncoderByType(mime)
        try {
            codec.configure(fmt, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            codec.start()
            val mux = MediaMuxer(path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            try {
                val info = MediaCodec.BufferInfo()
                var track = -1
                var pos = 0
                var ended = false
                var idle = 0
                while (idle++ < 200) {
                    if (!ended) {
                        val i = codec.dequeueInputBuffer(5000)
                        if (i >= 0) {
                            val buffer = codec.getInputBuffer(i)!!.order(ByteOrder.LITTLE_ENDIAN)
                            buffer.clear()
                            val n = minOf(buffer.remaining()/2, samples.size-pos, 1024)
                            repeat(n) { buffer.putShort((samples[pos+it].coerceIn(-1f,1f)*32767).toInt().toShort()) }
                            ended = n == 0
                            codec.queueInputBuffer(i,0,n*2,pos*1000000L/rate,if (ended) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0)
                            pos += n
                        }
                    }
                    val index = codec.dequeueOutputBuffer(info,5000)
                    if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        track = mux.addTrack(codec.outputFormat)
                        mux.start()
                    } else if (index >= 0) {
                        idle = 0
                        if (info.size > 0 && info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0) {
                            mux.writeSampleData(track,codec.getOutputBuffer(index)!!, info)
                        }
                        codec.releaseOutputBuffer(index,false)
                        if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) {
                            mux.stop()
                            return
                        }
                    }
                }
                error("Encoder timeout")
            } finally { mux.release() }
        } finally { codec.release() }
    }
}
