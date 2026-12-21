package com.twist.bathala_ide

import android.content.Context
import android.os.Environment
import com.android.apksig.ApkSigner
import java.io.File
import java.io.FileOutputStream
import java.security.KeyStore
import java.security.PrivateKey
import java.security.cert.X509Certificate
import java.util.zip.CRC32
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

/**
 * 100% Offline On-Device Android APK Packager & v1/v2/v3 Signer.
 * Packages a user's Bathala IDE project into a standalone installable APK
 * using the embedded minimal Android runtime shell + AXML manifest patching + Google apksig.
 */
object ApkBuilder {
    private const val SHELL_ASSET = "flutter_assets/assets/shell_template.apk"
    private const val KEYSTORE_ASSET = "flutter_assets/assets/bathala_debug.p12"
    private const val KEYSTORE_PASS = "bathalaide123"
    private const val KEY_ALIAS = "bathalaide"

    private const val PLACEHOLDER_PKG = "com.bathalaide.app00000000000000"
    private const val PLACEHOLDER_LABEL = "BathalaIDE_AppName_Placeholder"

    data class BuildResult(
        val apkPath: String,
        val downloadsPath: String?,
        val sizeBytes: Long,
        val durationMs: Long,
        val packageName: String,
        val appName: String,
        val fileCount: Int,
        val logs: List<String>
    )

    fun build(
        context: Context,
        projectDirPath: String,
        appName: String,
        rawPackageName: String
    ): BuildResult {
        val start = System.currentTimeMillis()
        val logs = mutableListOf<String>()

        val projectDir = File(projectDirPath)
        if (!projectDir.exists() || !projectDir.isDirectory) {
            throw IllegalArgumentException("Project directory not found: $projectDirPath")
        }

        val cleanName = appName.trim().ifEmpty { "BathalaApp" }
        val cleanPkg = sanitizePackageName(rawPackageName, cleanName)

        logs.add("[1/5] Preparing project '$cleanName' ($cleanPkg)...")

        val buildWorkDir = File(context.cacheDir, "apk_work")
        buildWorkDir.mkdirs()
        val unsignedApk = File(buildWorkDir, "unsigned_${System.currentTimeMillis()}.apk")

        val outDir = File(context.filesDir, "builds")
        outDir.mkdirs()
        val safeFileBase = cleanName.replace(Regex("[^A-Za-z0-9_-]"), "_").ifEmpty { "BathalaApp" }
        val signedApk = File(outDir, "${safeFileBase}.apk")
        if (signedApk.exists()) signedApk.delete()

        var packedFiles = 0

        logs.add("[2/5] Patching AndroidManifest.xml & packing runtime shell...")
        ZipOutputStream(FileOutputStream(unsignedApk)).use { zos ->
            // Copy shell template entries (patching AndroidManifest.xml, skipping default assets/www/)
            context.assets.open(SHELL_ASSET).use { shellStream ->
                ZipInputStream(shellStream).use { zis ->
                    var entry = zis.nextEntry
                    while (entry != null) {
                        val name = entry.name
                        if (!name.startsWith("META-INF/") && !name.startsWith("assets/www/")) {
                            val bytes = zis.readBytes()
                            val finalBytes = if (name == "AndroidManifest.xml") {
                                AxmlPatcher.patch(
                                    bytes,
                                    mapOf(
                                        PLACEHOLDER_PKG to cleanPkg,
                                        PLACEHOLDER_LABEL to cleanName
                                    )
                                )
                            } else {
                                bytes
                            }
                            if (name == "resources.arsc") {
                                writeStoredEntry(zos, name, finalBytes)
                            } else {
                                writeDeflatedEntry(zos, name, finalBytes)
                            }
                        }
                        zis.closeEntry()
                        entry = zis.nextEntry
                    }
                }
            }

            // Pack all user project files into assets/www/
            logs.add("[3/5] Bundling project source files into assets/www/...")
            val allFiles = projectDir.walkTopDown()
                .filter { it.isFile && !it.name.endsWith(".apk") && !it.name.startsWith(".") }
                .toList()

            for (file in allFiles) {
                val rel = file.relativeTo(projectDir).path.replace("\\", "/")
                val entryName = "assets/www/$rel"
                writeDeflatedEntry(zos, entryName, file.readBytes())
                packedFiles++
            }
        }
        logs.add("      Bundled $packedFiles project file(s).")

        // Sign APK with v1 + v2 + v3 (v4 disabled to avoid .idsig files)
        logs.add("[4/5] Signing APK (Scheme v1 + v2 + v3, RSA-2048)...")
        val ks = KeyStore.getInstance("PKCS12")
        context.assets.open(KEYSTORE_ASSET).use { ksStream ->
            ks.load(ksStream, KEYSTORE_PASS.toCharArray())
        }
        val privateKey = ks.getKey(KEY_ALIAS, KEYSTORE_PASS.toCharArray()) as PrivateKey
        val cert = ks.getCertificate(KEY_ALIAS) as X509Certificate

        val signerConfig = ApkSigner.SignerConfig.Builder(
            "BATHALAIDE",
            privateKey,
            listOf(cert)
        ).build()

        val signer = ApkSigner.Builder(listOf(signerConfig))
            .setInputApk(unsignedApk)
            .setOutputApk(signedApk)
            .setMinSdkVersion(24)
            .setV1SigningEnabled(true)
            .setV2SigningEnabled(true)
            .setV3SigningEnabled(true)
            .setV4SigningEnabled(false)
            .build()

        signer.sign()
        unsignedApk.delete()

        // Try also copying to public Downloads/BathalaIDE if writable
        var downloadsPath: String? = null
        try {
            val dlDir = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
                "BathalaIDE"
            )
            if (dlDir.exists() || dlDir.mkdirs()) {
                val dlFile = File(dlDir, "${safeFileBase}.apk")
                signedApk.copyTo(dlFile, overwrite = true)
                downloadsPath = dlFile.absolutePath
            }
        } catch (_: Exception) {
            // Optional convenience copy; internal FileProvider path always works
        }

        val elapsed = System.currentTimeMillis() - start
        logs.add("[5/5] BUILD SUCCESSFUL in ${elapsed}ms (${signedApk.length() / 1024} KB)")
        logs.add("      Output: ${signedApk.absolutePath}")
        if (downloadsPath != null) {
            logs.add("      Downloads copy: $downloadsPath")
        }

        return BuildResult(
            apkPath = signedApk.absolutePath,
            downloadsPath = downloadsPath,
            sizeBytes = signedApk.length(),
            durationMs = elapsed,
            packageName = cleanPkg,
            appName = cleanName,
            fileCount = packedFiles,
            logs = logs
        )
    }

    private fun writeDeflatedEntry(zos: ZipOutputStream, name: String, data: ByteArray) {
        val entry = ZipEntry(name)
        entry.method = ZipEntry.DEFLATED
        zos.putNextEntry(entry)
        zos.write(data)
        zos.closeEntry()
    }

    private fun writeStoredEntry(zos: ZipOutputStream, name: String, data: ByteArray) {
        val entry = ZipEntry(name)
        entry.method = ZipEntry.STORED
        entry.size = data.size.toLong()
        entry.compressedSize = data.size.toLong()
        val crc = CRC32()
        crc.update(data)
        entry.crc = crc.value
        zos.putNextEntry(entry)
        zos.write(data)
        zos.closeEntry()
    }

    private fun sanitizePackageName(raw: String, fallbackName: String): String {
        val cleaned = raw.trim().lowercase().replace(Regex("[^a-z0-9._]"), "")
        val parts = cleaned.split(".").filter { it.isNotEmpty() }.map { seg ->
            if (seg.first().isDigit()) "a$seg" else seg
        }
        if (parts.size >= 2) {
            return parts.joinToString(".")
        }
        val slug = fallbackName.lowercase().replace(Regex("[^a-z0-9]"), "").ifEmpty { "myapp" }
        val safeSlug = if (slug.first().isDigit()) "a$slug" else slug
        return "com.bathalaide.$safeSlug"
    }
}
