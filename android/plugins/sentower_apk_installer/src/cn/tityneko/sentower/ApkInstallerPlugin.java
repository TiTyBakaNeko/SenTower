package cn.tityneko.sentower;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import androidx.core.content.FileProvider;
import java.io.File;
import java.util.Arrays;
import java.util.List;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;

/**
 * Godot 4 v2 Android Plugin for in-app APK installation via FileProvider.
 * Uses androidx.core.content.FileProvider so Android 7.0+ never triggers FileUriExposedException.
 * Exposed singleton name: "SenTowerApkInstaller".
 */
public class ApkInstallerPlugin extends GodotPlugin {

    public ApkInstallerPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "SenTowerApkInstaller";
    }

    @Override
    public List<String> getPluginMethods() {
        return Arrays.asList(
            "canRequestPackageInstalls",
            "openUnknownSourcesSettings",
            "installApk"
        );
    }

    public boolean canRequestPackageInstalls() {
        Context ctx = resolveContext();
        if (ctx == null) {
            return false;
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            return ctx.getPackageManager().canRequestPackageInstalls();
        }
        return true;
    }

    public boolean openUnknownSourcesSettings() {
        Context ctx = resolveContext();
        if (ctx == null) {
            return false;
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Uri pkgUri = Uri.parse("package:" + ctx.getPackageName());
                Intent intent = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, pkgUri);
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                ctx.startActivity(intent);
                return true;
            }
            return true;
        } catch (Throwable t) {
            return false;
        }
    }

    public String installApk(String absPath) {
        Context ctx = resolveContext();
        if (ctx == null) {
            return jsonResult(false, "no_context", "Android Context 不可用", "");
        }
        if (absPath == null || absPath.trim().isEmpty()) {
            return jsonResult(false, "empty_path", "安装包路径为空", "");
        }
        File apkFile = new File(absPath.trim());
        if (!apkFile.exists() || !apkFile.isFile() || apkFile.length() <= 0L) {
            return jsonResult(false, "file_missing", "安装包文件不存在或为空", "");
        }
        if (!canRequestPackageInstalls()) {
            return jsonResult(false, "permission_required", "请先允许安装未知来源应用", "");
        }
        try {
            String authority = ctx.getPackageName() + ".fileprovider";
            Uri contentUri = FileProvider.getUriForFile(ctx, authority, apkFile);
            Intent intent = new Intent(Intent.ACTION_VIEW);
            intent.setDataAndType(contentUri, "application/vnd.android.package-archive");
            intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK);
            Activity act = getActivity();
            if (act != null) {
                act.startActivity(intent);
            } else {
                ctx.startActivity(intent);
            }
            return jsonResult(true, "launched", "已调起系统安装器", contentUri.toString());
        } catch (Throwable t) {
            String msg = t.getMessage() != null ? t.getMessage() : t.getClass().getSimpleName();
            return jsonResult(false, "launch_failed", msg, "");
        }
    }

    private Context resolveContext() {
        Activity act = getActivity();
        if (act != null) {
            return act;
        }
        return getContext();
    }

    private static String escapeJson(String s) {
        if (s == null) {
            return "";
        }
        StringBuilder sb = new StringBuilder(s.length() + 8);
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '\\': sb.append("\\\\"); break;
                case '"': sb.append("\\\""); break;
                case '\n': sb.append("\\n"); break;
                case '\r': sb.append("\\r"); break;
                case '\t': sb.append("\\t"); break;
                default: sb.append(c); break;
            }
        }
        return sb.toString();
    }

    private static String jsonResult(boolean ok, String code, String message, String uri) {
        return "{\"ok\":" + (ok ? "true" : "false")
            + ",\"code\":\"" + escapeJson(code) + "\""
            + ",\"message\":\"" + escapeJson(message) + "\""
            + ",\"uri\":\"" + escapeJson(uri) + "\"}";
    }
}
