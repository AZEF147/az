package com.godot.game;

import android.app.Activity;
import android.content.Context;
import android.net.ConnectivityManager;
import android.net.NetworkCapabilities;

import androidx.annotation.NonNull;

import com.google.android.gms.ads.AdError;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.FullScreenContentCallback;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;

/** AdMob rewarded ads for Godot (no third-party plugin). */
public class AzAds extends GodotPlugin {
    private RewardedAd ad;
    private volatile boolean ready = false;
    private boolean loading = false;
    private boolean earned = false;
    private String unit = "";
    private volatile String lastError = "";

    public AzAds(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "AzAds";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("closed", Boolean.class));
        return signals;
    }

    @UsedByGodot
    public void start(String unitId) {
        unit = unitId;
        final Activity activity = getActivity();
        if (activity == null) return;
        activity.runOnUiThread(() -> {
            MobileAds.initialize(activity);
            load();
        });
    }

    @UsedByGodot
    public boolean isReady() {
        return ready;
    }

    private void load() {
        final Activity activity = getActivity();
        if (activity == null || loading || ready) return;
        loading = true;
        RewardedAd.load(activity, unit, new AdRequest.Builder().build(), new RewardedAdLoadCallback() {
            @Override
            public void onAdLoaded(@NonNull RewardedAd loaded) {
                ad = loaded;
                loading = false;
                ready = true;
                lastError = "";
            }

            @Override
            public void onAdFailedToLoad(@NonNull LoadAdError error) {
                ad = null;
                loading = false;
                ready = false;
                lastError = error.getCode() + ": " + error.getMessage();
            }
        });
    }

    /** True when Android says the phone has a working internet connection. */
    @UsedByGodot
    public boolean isOnline() {
        final Activity activity = getActivity();
        if (activity == null) return false;
        ConnectivityManager cm = (ConnectivityManager) activity.getSystemService(Context.CONNECTIVITY_SERVICE);
        if (cm == null || cm.getActiveNetwork() == null) return false;
        NetworkCapabilities nc = cm.getNetworkCapabilities(cm.getActiveNetwork());
        return nc != null && nc.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED);
    }

    @UsedByGodot
    public String lastError() {
        return lastError;
    }

    /** Switches the ad unit (real or Google test) and loads it. */
    @UsedByGodot
    public void use(String unitId) {
        final Activity activity = getActivity();
        if (activity == null) return;
        activity.runOnUiThread(() -> {
            unit = unitId;
            ad = null;
            ready = false;
            loading = false;
            lastError = "";
            load();
        });
    }

    /** Loads again if nothing is ready yet (e.g. no internet the first time). */
    @UsedByGodot
    public void retry() {
        final Activity activity = getActivity();
        if (activity != null) activity.runOnUiThread(this::load);
    }

    @UsedByGodot
    public void show() {
        final Activity activity = getActivity();
        if (activity == null) return;
        activity.runOnUiThread(() -> {
            if (ad == null) {
                emitSignal("closed", false);
                load();
                return;
            }
            earned = false;
            ready = false;
            ad.setFullScreenContentCallback(new FullScreenContentCallback() {
                @Override
                public void onAdDismissedFullScreenContent() {
                    ad = null;
                    emitSignal("closed", earned);
                    load();
                }

                @Override
                public void onAdFailedToShowFullScreenContent(@NonNull AdError error) {
                    ad = null;
                    emitSignal("closed", false);
                    load();
                }
            });
            ad.show(activity, rewardItem -> earned = true);
        });
    }
}
