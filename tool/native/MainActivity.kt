// 아임노트 전용 폴더 (대표님 12-03): 백업 파일을 「다운로드/ImNote」 폴더에 바로 저장하고,
// 복구할 때 파일 창이 그 폴더를 바로 열게 한다. patch_android.py 가 제작 때 이 파일로 MainActivity 를 바꾼다.
package __PKG__

import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// 지문 잠금(local_auth)은 FragmentActivity 가 있어야 해서 FlutterFragmentActivity (대표님 12-06)
class MainActivity : FlutterFragmentActivity() {
    private val folder = "ImNote"
    private val pickCode = 7301
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "daykok/files").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "save" -> result.success(save(call.argument<String>("name") ?: "backup.json", call.argument<ByteArray>("bytes") ?: ByteArray(0)))
                    "list" -> result.success(list())
                    "read" -> result.success(read(call.argument<String>("uri") ?: ""))
                    "pick" -> pick(result)
                    "delete" -> result.success(try { contentResolver.delete(Uri.parse(call.argument<String>("uri") ?: ""), null, null) > 0 } catch (e: Exception) { false })
                    "has" -> result.success(has(call.argument<List<String>>("pkgs") ?: emptyList()))
                    "send" -> result.success(send(call.argument<String>("uri") ?: "", call.argument<String>("pkg") ?: ""))
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("files", e.message, null)
            }
        }
    }

    private fun save(name: String, bytes: ByteArray): String? {
        if (Build.VERSION.SDK_INT < 29) return null
        val v = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, name)
            put(MediaStore.MediaColumns.MIME_TYPE, "application/json")
            put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/" + folder)
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, v) ?: return null
        val out = contentResolver.openOutputStream(uri) ?: return null
        out.use { it.write(bytes) }
        return uri.toString()
    }

    // 드라이브·MYBOX·카톡이 깔려 있나 (대표님 12-05: 고르면 그 앱이 바로 열리게)
    private fun has(pkgs: List<String>): Map<String, Boolean> = pkgs.associateWith { p ->
        try {
            packageManager.getPackageInfo(p, 0)
            true
        } catch (e: Exception) {
            false
        }
    }

    // 저장해 둔 백업 파일을 그 앱으로 바로 넘김 (공유 창을 거치지 않음)
    private fun send(uri: String, pkg: String): String {
        val u = Uri.parse(uri)
        val i = Intent(Intent.ACTION_SEND).apply {
            type = "application/json"
            putExtra(Intent.EXTRA_STREAM, u)
            clipData = android.content.ClipData.newRawUri("", u)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            setPackage(pkg)
        }
        return try {
            startActivity(i)
            "ok"
        } catch (e: Exception) {
            // json 을 안 받는 앱이면 종류를 넓혀 한 번 더
            try {
                i.type = "*/*"
                startActivity(i)
                "ok"
            } catch (e2: Exception) {
                "none"
            }
        }
    }

    private fun list(): List<Map<String, Any>> {
        val found = ArrayList<Map<String, Any>>()
        if (Build.VERSION.SDK_INT < 29) return found
        val col = MediaStore.Downloads.EXTERNAL_CONTENT_URI
        val proj = arrayOf(MediaStore.MediaColumns._ID, MediaStore.MediaColumns.DISPLAY_NAME, MediaStore.MediaColumns.SIZE, MediaStore.MediaColumns.DATE_MODIFIED)
        val sel = MediaStore.MediaColumns.RELATIVE_PATH + " LIKE ?"
        val args = arrayOf(Environment.DIRECTORY_DOWNLOADS + "/" + folder + "%")
        contentResolver.query(col, proj, sel, args, MediaStore.MediaColumns.DATE_MODIFIED + " DESC")?.use { c ->
            while (c.moveToNext()) {
                val id = c.getLong(0)
                found.add(mapOf(
                    "uri" to Uri.withAppendedPath(col, id.toString()).toString(),
                    "name" to (c.getString(1) ?: ""),
                    "size" to c.getLong(2),
                    "at" to c.getLong(3) * 1000L,
                ))
            }
        }
        return found
    }

    private fun read(uri: String): ByteArray? {
        val input = contentResolver.openInputStream(Uri.parse(uri)) ?: return null
        return input.use { it.readBytes() }
    }

    private fun pick(result: MethodChannel.Result) {
        pending?.success(null)
        pending = result
        val i = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            if (Build.VERSION.SDK_INT >= 26) {
                putExtra(DocumentsContract.EXTRA_INITIAL_URI, DocumentsContract.buildDocumentUri("com.android.externalstorage.documents", "primary:" + Environment.DIRECTORY_DOWNLOADS + "/" + folder))
            }
        }
        try {
            startActivityForResult(i, pickCode)
        } catch (e: Exception) {
            pending = null
            result.error("files", e.message, null)
        }
    }

    @Deprecated("FlutterActivity 는 아직 이 방식을 씀")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == pickCode) {
            val r = pending
            pending = null
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                r?.success(null)
                return
            }
            try {
                r?.success(contentResolver.openInputStream(uri)?.use { it.readBytes() })
            } catch (e: Exception) {
                r?.error("files", e.message, null)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }
}
