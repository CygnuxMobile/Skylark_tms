package com.cygnux.skylarkexp

import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    @Deprecated("Deprecated in Java")
    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        if (
            (intent.action == MediaStore.ACTION_IMAGE_CAPTURE ||
                intent.action == MediaStore.ACTION_VIDEO_CAPTURE) &&
            intent.clipData == null
        ) {
            val outputUri = getOutputUri(intent)
            if (outputUri != null) {
                intent.clipData = ClipData.newRawUri("", outputUri)
                intent.addFlags(
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                )
            }
        }
        @Suppress("DEPRECATION")
        super.startActivityForResult(intent, requestCode, options)
    }

    @Suppress("DEPRECATION")
    private fun getOutputUri(intent: Intent): Uri? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(MediaStore.EXTRA_OUTPUT, Uri::class.java)
        } else {
            intent.getParcelableExtra(MediaStore.EXTRA_OUTPUT)
        }
    }
}
