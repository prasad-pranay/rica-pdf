package com.example.rica

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import android.util.Log
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.InputStream
import androidx.core.content.FileProvider
import java.io.File

class MainActivity : FlutterActivity() {

    // Your existing channel
    private val OPEN_FILE_CHANNEL = "open_file_channel"
    private var openFileMethodChannel: MethodChannel? = null

    // New channel for file name / mime / bytes
    private val FILE_HELPER_CHANNEL = "file_helper_channel"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Existing channel
        openFileMethodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            OPEN_FILE_CHANNEL
        )

        // New channel
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            FILE_HELPER_CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "getFileName" -> {
                    val uri = Uri.parse(call.argument<String>("uri"))
                    val cursor = contentResolver.query(uri, null, null, null, null)

                    cursor?.let {
                        val nameIndex = it.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                        it.moveToFirst()
                        val name = it.getString(nameIndex)
                        it.close()
                        result.success(name)
                    } ?: result.success(null)
                }

                "getMimeType" -> {
                    val uri = Uri.parse(call.argument<String>("uri"))
                    val mime = contentResolver.getType(uri)
                    result.success(mime)
                }

                "readBytes" -> {
                    val uri = Uri.parse(call.argument<String>("uri"))
                    val input: InputStream? = contentResolver.openInputStream(uri)

                    val bytes = input?.readBytes()
                    input?.close()

                    if (bytes != null) {
                        result.success(bytes)
                    } else {
                        result.error("READ_ERROR", "Unable to read bytes", null)
                    }
                }

                "readContentUri" -> {
                    val uriString = call.arguments as String
                    val uri = Uri.parse(uriString)

                    try {
                        val inputStream = contentResolver.openInputStream(uri)
                        if (inputStream != null) {
                            val bytes = inputStream.readBytes()
                            inputStream.close()
                            result.success(bytes)
                        } else {
                            result.error("STREAM_ERROR", "Failed to open stream", null)
                        }
                    } catch (e: Exception) {
                        result.error("READ_ERROR", e.message, null)
                    }
                }

                "openWith" -> {
                    val path = call.argument<String>("path")
                    if (path != null) {
                        openWith(path)
                        result.success(true)
                    } else {
                        result.error("NO_PATH", "Path is null", null)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent) {
        if (intent.action == Intent.ACTION_VIEW) {

            val uri: Uri? = intent.data
            if (uri != null) {
                val path = uri.toString()
                Log.d("OPEN_FILE", "Received file: $path")

                // Using your existing method channel
                openFileMethodChannel?.invokeMethod("openFile", path)
            }
        }
    }
    private fun openWith(path: String) {
        val file = File(path)
        val uri = FileProvider.getUriForFile(
            this,
            "$packageName.fileprovider",
            file
        )
    
        val intent = Intent(Intent.ACTION_VIEW)
        intent.setDataAndType(uri, contentResolver.getType(uri))
        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    
        startActivity(Intent.createChooser(intent, "Open with"))
    }

}
