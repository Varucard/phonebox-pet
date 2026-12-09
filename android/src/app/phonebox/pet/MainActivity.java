package app.phonebox.pet;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.CookieManager;
import android.webkit.DownloadListener;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.Locale;

/** The pets' page on the computer, full screen: PhoneBox Pet's phone page, without the browser around it. */
public class MainActivity extends Activity {
    private static final int BG = Color.parseColor("#0f172a");
    private static final boolean ES = "es".equals(Locale.getDefault().getLanguage());
    private static final String ADDRESS = "app.phonebox.pet.ADDRESS";   // the icon's long-press shortcut
    private SharedPreferences prefs;
    private WebView web;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().setStatusBarColor(BG);
        getWindow().setNavigationBarColor(BG);
        prefs = getSharedPreferences("pet", MODE_PRIVATE);
        String url = prefs.getString("url", "");
        if (url.isEmpty() || ADDRESS.equals(getIntent().getAction())) askAddress(null); else open(url);
    }

    @Override
    protected void onNewIntent(Intent i) {
        super.onNewIntent(i);
        if (ADDRESS.equals(i.getAction())) askAddress(null);
    }

    private void open(String url) {
        web = new WebView(this);
        web.setBackgroundColor(BG);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        CookieManager.getInstance().setAcceptCookie(true);
        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                return !sameHost(r.getUrl(), Uri.parse(url));   // only the computer's page opens here
            }
            @Override
            public void onReceivedError(WebView v, WebResourceRequest r, WebResourceError e) {
                if (r.isForMainFrame()) failed(url);
            }
            @Override
            @SuppressWarnings("deprecation")
            public void onReceivedError(WebView v, int code, String what, String failing) {
                if (android.os.Build.VERSION.SDK_INT < 23) failed(url);   // Android 5 and 6.0 call only this one
            }
        });
        // a download (the app itself, from the PIN page) goes to the browser, which knows how to save and open it
        web.setDownloadListener(new DownloadListener() {
            @Override
            public void onDownloadStart(String link, String agent, String disposition, String type, long length) {
                try { startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(link))); } catch (Exception ignored) { }
            }
        });
        setContentView(web);
        web.loadUrl(url);
    }

    private void failed(String url) {
        askAddress(ES ? "No se pudo abrir " + url + ".\n¿La compu está prendida, en el mismo wifi y con la página del celular encendida?"
                : "Could not open " + url + ".\nIs the computer on, on the same Wi-Fi, with the phone page turned on?");
    }

    private static boolean sameHost(Uri a, Uri b) {
        return a.getHost() != null && a.getHost().equals(b.getHost()) && a.getPort() == b.getPort();
    }

    private void askAddress(String problem) {
        if (web != null) { web.destroy(); web = null; }
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setBackgroundColor(BG);
        int pad = dp(28);
        box.setPadding(pad, pad, pad, pad);
        TextView title = text(getString(R.string.app_name), 26);
        TextView hint = text(problem != null ? problem : ES
                ? "Escribí la dirección que muestra la ventana de PhoneBox Pet en la compu, en \"En el celular, sin PhoneBox\"."
                : "Type the address the PhoneBox Pet window on the computer shows, under \"On the phone, without PhoneBox\".", 15);
        EditText field = new EditText(this);
        field.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_URI);
        field.setTextColor(Color.WHITE);
        field.setHintTextColor(Color.GRAY);
        field.setHint("http://192.168.1.20:8790");
        field.setText(prefs.getString("url", ""));
        field.setSingleLine(true);
        Button retry = new Button(this);
        retry.setText(problem != null ? (ES ? "Reintentar" : "Try again") : (ES ? "Abrir" : "Open"));
        retry.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View v) {
            String u = field.getText().toString().trim();
            if (u.isEmpty()) return;
            if (!u.startsWith("http://") && !u.startsWith("https://")) u = "http://" + u;
            if (Uri.parse(u).getPort() < 0) u = u.replaceAll("/+$", "") + ":8790";
            prefs.edit().putString("url", u).apply();
            open(u);
        } });
        box.addView(title); box.addView(hint); box.addView(field); box.addView(retry);
        for (int i = 0; i < box.getChildCount(); i++) {
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.topMargin = dp(12);
            box.getChildAt(i).setLayoutParams(lp);
        }
        setContentView(box);
    }

    private TextView text(String s, int size) {
        TextView t = new TextView(this);
        t.setText(s); t.setTextSize(size); t.setTextColor(Color.parseColor("#eef2f6")); t.setGravity(Gravity.CENTER);
        return t;
    }

    private int dp(int v) { return Math.round(v * getResources().getDisplayMetrics().density); }

    @Override
    protected void onPause() { super.onPause(); CookieManager.getInstance().flush(); }

    @Override
    public void onBackPressed() {
        // back leaves, from the pets too; the address is changed from the icon's long press or when the page does not open
        if (web != null && web.canGoBack()) web.goBack(); else super.onBackPressed();
    }
}
