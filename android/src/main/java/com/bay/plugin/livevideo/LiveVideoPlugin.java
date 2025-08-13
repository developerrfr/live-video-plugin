package com.bay.plugin.livevideo;

import com.getcapacitor.Logger;

public class LiveVideoPlugin {

    public String echo(String value) {
        Logger.info("Echo", value);
        return value;
    }
}
