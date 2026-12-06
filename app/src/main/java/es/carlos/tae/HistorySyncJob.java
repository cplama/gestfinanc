package es.carlos.tae;

import android.annotation.SuppressLint;
import android.app.job.*;
import android.content.ComponentName;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.webkit.*;
import java.io.*;
import java.nio.charset.StandardCharsets;

public class HistorySyncJob extends JobService {
    private static final int JOB_ID = 1601;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private WebView worker;

    static void schedule(Context context) {
        JobScheduler scheduler = context.getSystemService(JobScheduler.class);
        if (scheduler.getPendingJob(JOB_ID) == null) {
            scheduler.schedule(new JobInfo.Builder(JOB_ID, new ComponentName(context, HistorySyncJob.class))
                    .setPeriodic(15 * 60_000L).setPersisted(true)
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY).build());
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    @Override public boolean onStartJob(JobParameters params) {
        final String html;
        try (InputStream input = getAssets().open("calculator.html");
             ByteArrayOutputStream bytes = new ByteArrayOutputStream()) {
            byte[] buf = new byte[8192];
            int len;
            while ((len = input.read(buf)) != -1) bytes.write(buf, 0, len);
            html = bytes.toString(StandardCharsets.UTF_8.name()).replaceFirst("<html ", "<html data-sync-job ");
        } catch (IOException error) { return false; }
        worker = new WebView(this);
        WebSettings settings = worker.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        worker.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest req) { return true; }
        });
        worker.loadDataWithBaseURL("https://appassets.androidplatform.net/", html, "text/html", "UTF-8", null);
        WebView current = worker;
        handler.postDelayed(new Runnable() {
            int polls = 0;
            @Override public void run() {
                if (worker != current) return;
                current.evaluateJavascript("window.jobSyncState", result -> {
                    if (worker != current) return;
                    if ("\"done\"".equals(result) || "\"retry\"".equals(result) || ++polls >= 120) {
                        stopWorker();
                        jobFinished(params, false); // Periodic job will retry on its next run.
                    } else handler.postDelayed(this, 1000);
                });
            }
        }, 1000);
        return true;
    }

    private void stopWorker() {
        handler.removeCallbacksAndMessages(null);
        if (worker != null) { worker.destroy(); worker = null; }
    }

    @Override public boolean onStopJob(JobParameters params) { stopWorker(); return true; }
}
