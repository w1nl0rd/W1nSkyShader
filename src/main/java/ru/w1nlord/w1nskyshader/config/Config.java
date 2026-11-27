
package ru.w1nlord.w1nskyshader.config;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import lombok.Getter;
import lombok.Setter;
import net.fabricmc.loader.api.FabricLoader;
import ru.w1nlord.w1nskyshader.render.shader.ShaderType;

import java.awt.Color;
import java.nio.file.Files;
import java.nio.file.Path;

public final class Config {
    private static final Gson GSON = new GsonBuilder().setPrettyPrinting().create();
    private static final Path PATH = FabricLoader.getInstance().getConfigDir().resolve("w1nskyshader.json");
    private static Data data = new Data();

    private Config() {}

    @Getter
    @Setter
    private static final class Data {
        private boolean enabled = true;
        private ShaderType type = ShaderType.LINES;
        private float alpha = 1.0F, scale = 5.0F, intensity = 0.01F, speed = 1.0F;
        private int color;
    }

    public static boolean isEnabled() { return data.isEnabled(); }
    public static ShaderType getType() { return data.getType(); }
    public static float getAlpha() { return data.getAlpha(); }
    public static float getScale() { return data.getScale(); }
    public static float getIntensity() { return data.getIntensity(); }
    public static float getSpeed() { return data.getSpeed(); }
    public static Color getColor() { return new Color(data.getColor(), true); }

    public static void setEnabled(boolean value) { data.setEnabled(value); }
    public static void setType(ShaderType value) { data.setType(value == null ? ShaderType.LINES : value); }
    public static void setAlpha(float value) { data.setAlpha(Math.clamp(value, 0.3F, 1.0F)); }
    public static void setScale(float value) { data.setScale(Math.clamp(value, 1.0F, 20.0F)); }
    public static void setIntensity(float value) { data.setIntensity(Math.clamp(value, 0.001F, 0.05F)); }
    public static void setSpeed(float value) { data.setSpeed(Math.clamp(value, 0.1F, 5.0F)); }
    public static void setColor(Color value) { data.setColor(value == null ? 0 : value.getRGB()); }

    public static void load() {
        try {
            if (Files.exists(PATH)) {
                Data loaded = GSON.fromJson(Files.readString(PATH), Data.class);
                if (loaded != null) data = loaded;
            }
        } catch (Exception e) {
            System.err.println("Failed to load W1nSkyShader config: " + e.getMessage());
        }
        validate();
    }

    private static void validate() {
        if (data.getType() == null) data.setType(ShaderType.LINES);
        if (!Float.isFinite(data.getAlpha()) || data.getAlpha() < 0.3F || data.getAlpha() > 1.0F) data.setAlpha(1.0F);
        if (!Float.isFinite(data.getScale()) || data.getScale() < 1.0F || data.getScale() > 20.0F) data.setScale(5.0F);
        if (!Float.isFinite(data.getIntensity()) || data.getIntensity() < 0.001F || data.getIntensity() > 0.05F) data.setIntensity(0.01F);
        if (!Float.isFinite(data.getSpeed()) || data.getSpeed() < 0.1F || data.getSpeed() > 5.0F) data.setSpeed(1.0F);
    }

    public static void save() {
        try {
            Files.createDirectories(PATH.getParent());
            Files.writeString(PATH, GSON.toJson(data));
        } catch (Exception e) {
            System.err.println("Failed to save W1nSkyShader config: " + e.getMessage());
        }
    }
}
