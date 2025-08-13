package com.bay.plugin.livevideo;

import android.annotation.SuppressLint;
import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.util.DisplayMetrics;
import android.util.Log;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.FrameLayout;

import static android.view.View.GONE;
import static android.view.View.VISIBLE;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

import cn.nodemedia.NodePublisher;

@CapacitorPlugin(name = "LiveVideoPlugin")
public class LiveVideoPluginPlugin extends Plugin {

    private NodePublisher nodePublisher;
    FrameLayout frameLayout;
    boolean minimizeMode = false;
    Button switchCameraBtn;
    Button stopButton;
    Button minimizeBtn;
    ViewGroup.LayoutParams originalLayoutParams;
    float orgX;
    float orgY;
    private LiveVideoPlugin implementation = new LiveVideoPlugin();

    @PluginMethod
    public void echo(PluginCall call) {
        String value = call.getString("value");

        JSObject ret = new JSObject();
        ret.put("value", implementation.echo(value));
        call.resolve(ret);
    }

    @SuppressLint({"ClickableViewAccessibility", "UseCompatLoadingForDrawables"})
    @PluginMethod
    public void startStream(PluginCall call) {
        Context context = getContext();
        String streamLink = call.getString("streamLink");
        if (streamLink == null) {
        call.reject("Missing streamLink");
        return;
        }
        getActivity().runOnUiThread(() -> {

        // Create FrameLayout
        frameLayout = new FrameLayout(context);
        FrameLayout.LayoutParams frameParams = new FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.MATCH_PARENT
        );
        frameLayout.setLayoutParams(frameParams);


        // Create Button
        stopButton = new Button(context);
        FrameLayout.LayoutParams buttonParams = new FrameLayout.LayoutParams(
            dpToPx(context,56),
            dpToPx(context,56)
        );
        buttonParams.gravity = Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL;
        buttonParams.bottomMargin =  dpToPx(context,16);
        stopButton.setLayoutParams(buttonParams);

        // Set background drawable and text color
        stopButton.setBackground(context.getDrawable(R.drawable.ic_stop));
        stopButton.setTextColor(Color.WHITE);
        stopButton.setId(View.generateViewId()); // optional, or set manually
        stopButton.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
            stop();
            }
        });
        // Add button to frame
        frameLayout.addView(stopButton);

        // Create Button
        switchCameraBtn = new Button(context);
        FrameLayout.LayoutParams switchCameraBtnParams = new FrameLayout.LayoutParams(
                dpToPx(context,32),
                dpToPx(context,32)
        );
        switchCameraBtnParams.gravity = Gravity.BOTTOM | Gravity.RIGHT;
        switchCameraBtnParams.bottomMargin =  dpToPx(context,24);
        switchCameraBtnParams.rightMargin =  dpToPx(context,24);
        switchCameraBtn.setLayoutParams(switchCameraBtnParams);

        // Set background drawable and text color
        switchCameraBtn.setBackground(context.getDrawable(R.drawable.ic_cameraswitch));
        switchCameraBtn.setTextColor(Color.WHITE);
        switchCameraBtn.setBackgroundTintList(ColorStateList.valueOf(Color.WHITE));
        switchCameraBtn.setId(View.generateViewId());
        switchCameraBtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
            switchCamera();
            }
        });
        // Add button to frame
        frameLayout.addView(switchCameraBtn);


        Button liveImg = new Button(context);
        FrameLayout.LayoutParams liveImgParams = new FrameLayout.LayoutParams(
                dpToPx(context,56),
                dpToPx(context,56)
        );
        liveImgParams.gravity = Gravity.TOP | Gravity.RIGHT;
        liveImg.setLayoutParams(liveImgParams);
        liveImg.setBackground(context.getDrawable(R.drawable.ic_live));
        liveImg.setBackgroundTintList(ColorStateList.valueOf(Color.RED));
        liveImg.setId(View.generateViewId());
        frameLayout.addView(liveImg);

        minimizeBtn = new Button(context);
        FrameLayout.LayoutParams minimizeBtnParams = new FrameLayout.LayoutParams(
                dpToPx(context,32),
                dpToPx(context,32)
        );
        minimizeBtnParams.gravity = Gravity.BOTTOM | Gravity.LEFT;
        minimizeBtnParams.bottomMargin =  dpToPx(context,24);
        minimizeBtnParams.leftMargin =  dpToPx(context,24);
        minimizeBtn.setLayoutParams(minimizeBtnParams);
        minimizeBtn.setBackground(context.getDrawable(R.drawable.ic_minimize));
        minimizeBtn.setBackgroundTintList(ColorStateList.valueOf(Color.WHITE));
        minimizeBtn.setId(View.generateViewId());
        minimizeBtn.setOnClickListener(v -> {
            minimizeMode = !minimizeMode;
            minimizeVideo();
        });
        frameLayout.addView(minimizeBtn);

        frameLayout.setOnTouchListener(new View.OnTouchListener() {
            private float dX, dY;
            @Override
            public boolean onTouch(View v, MotionEvent event) {
            if(minimizeMode){
                switch (event.getAction()) {
                case MotionEvent.ACTION_DOWN:
                    dX = v.getX() - event.getRawX();
                    dY = v.getY() - event.getRawY();
                    return true;
                case MotionEvent.ACTION_MOVE:
                    v.animate()
                            .x(event.getRawX() + dX)
                            .y(event.getRawY() + dY)
                            .setDuration(0)
                            .start();
                    return true;
                default:
                    return false;
                }
            }
            return false;
            }
        });


        getActivity().addContentView(frameLayout, frameParams);

        originalLayoutParams = frameLayout.getLayoutParams();
        orgX = frameLayout.getX();
        orgY = frameLayout.getY();

        nodePublisher = new NodePublisher(context, "");
        nodePublisher.setAudioCodecParam(NodePublisher.NMC_CODEC_ID_AAC, NodePublisher.NMC_PROFILE_AUTO, 48000, 1, 64_000);
        nodePublisher.setVideoOrientation(NodePublisher.VIDEO_ORIENTATION_PORTRAIT);
        nodePublisher.setVideoCodecParam(NodePublisher.NMC_CODEC_ID_H264, NodePublisher.NMC_PROFILE_AUTO, 480, 854, 30, 1_000_000);
        nodePublisher.attachView(frameLayout);
        nodePublisher.openCamera(false);
        nodePublisher.start(streamLink);
        call.resolve();
        });
    }

    private int dpToPx(Context context, int dp) {
        float density = context.getResources().getDisplayMetrics().density;
        return Math.round(dp * density);
    }

    @PluginMethod
    public void stopStream(PluginCall call) {
        if (nodePublisher != null) {
        nodePublisher.stop();
        }
        call.resolve();
    }

    private void stop(){
        if (nodePublisher != null) {
          nodePublisher.closeCamera();
          nodePublisher.stop();
          notifyListeners("liveVideoStopped", new JSObject());
        }
        frameLayout.setVisibility(GONE);
    }

    private void switchCamera(){
        if (nodePublisher != null){
        nodePublisher.switchCamera();
        }
    }

    @SuppressLint("UseCompatLoadingForDrawables")
    private void minimizeVideo(){
        // Hide btn
        Context context = getContext();
        DisplayMetrics displayMetrics = context.getResources().getDisplayMetrics();

        int width = displayMetrics.widthPixels;
        int height = displayMetrics.heightPixels;

        if(minimizeMode){
        stopButton.setVisibility(GONE);
        switchCameraBtn.setVisibility(GONE);
        minimizeBtn.setBackground(context.getDrawable(R.drawable.ic_zoom));

        FrameLayout.LayoutParams minimizeBtnParams = new FrameLayout.LayoutParams(
                dpToPx(context,32),
                dpToPx(context,32)
        );
        minimizeBtnParams.gravity = Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL;
        minimizeBtnParams.bottomMargin =  dpToPx(context,16);
        minimizeBtn.setLayoutParams(minimizeBtnParams);

        FrameLayout.LayoutParams newParams = new FrameLayout.LayoutParams(
                width / 4, height/4
        );
        newParams.gravity = Gravity.BOTTOM | Gravity.END;
        frameLayout.setLayoutParams(newParams);
        } else {
        stopButton.setVisibility(VISIBLE);
        switchCameraBtn.setVisibility(VISIBLE);

        minimizeBtn.setBackground(context.getDrawable(R.drawable.ic_minimize));
        FrameLayout.LayoutParams minimizeBtnParams = new FrameLayout.LayoutParams(
                dpToPx(context,32),
                dpToPx(context,32)
        );
        minimizeBtnParams.gravity = Gravity.BOTTOM | Gravity.LEFT;
        minimizeBtnParams.bottomMargin =  dpToPx(context,16);
        minimizeBtn.setLayoutParams(minimizeBtnParams);

        frameLayout.setX(0);
        frameLayout.setY(0);
        frameLayout.setTranslationX(0);
        frameLayout.setTranslationY(0);
        frameLayout.setLayoutParams(originalLayoutParams);
        }
    }

    @Override
    protected void handleOnDestroy() {
      super.handleOnDestroy();
      if (nodePublisher != null) {
        nodePublisher.closeCamera();
        nodePublisher.stop();
        Log.d("handleOnDestroy", "onDestroy called");
        notifyListeners("liveVideoStopped", new JSObject());
      }
    }
}
