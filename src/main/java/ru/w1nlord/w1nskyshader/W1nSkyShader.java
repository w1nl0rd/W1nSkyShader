
package ru.w1nlord.w1nskyshader;

import net.fabricmc.api.ModInitializer;
import ru.w1nlord.w1nskyshader.config.Config;

public final class W1nSkyShader implements ModInitializer {
    @Override
    public void onInitialize() {
        Config.load();
    }
}
