
package ru.w1nlord.w1nskyshader.render.shader.impl;

import net.minecraft.client.gl.GlUniform;
import net.minecraft.client.gl.ShaderProgram;
import net.minecraft.client.render.Camera;
import org.joml.Vector3f;
import ru.w1nlord.w1nskyshader.config.Config;
import ru.w1nlord.w1nskyshader.render.shader.Shader;

public final class SkyShader extends Shader {
    private long startTime = -1L;

    private GlUniform timeUniform, resolutionUniform, colorUniform, alphaUniform;
    private GlUniform speedUniform, scaleUniform, intensityUniform, fovUniform;
    private GlUniform cameraRightUniform, cameraUpUniform, cameraForwardUniform;

    private final Vector3f forward = new Vector3f();
    private final Vector3f right = new Vector3f();
    private final Vector3f up = new Vector3f();

    public SkyShader() {
        super(Config.getType().getKey());
    }

    public boolean prepare(float width, float height) {
        setKey(Config.getType().getKey());
        if (!loadProgram()) return false;

        if (startTime < 0L) startTime = System.nanoTime();

        updateUniforms((System.nanoTime() - startTime) / 1_000_000_000.0F, width, height);
        return true;
    }

    public ShaderProgram getLoadedProgram() {
        return getProgram();
    }

    @Override
    protected void onProgramLoaded(ShaderProgram program) {
        timeUniform = program.getUniform("uTime");
        resolutionUniform = program.getUniform("uResolution");
        colorUniform = program.getUniform("uColor");
        alphaUniform = program.getUniform("uAlpha");
        speedUniform = program.getUniform("uSpeed");
        scaleUniform = program.getUniform("uScale");
        intensityUniform = program.getUniform("uIntensity");
        fovUniform = program.getUniform("uFov");
        cameraRightUniform = program.getUniform("uCamRight");
        cameraUpUniform = program.getUniform("uCamUp");
        cameraForwardUniform = program.getUniform("uCamForward");
    }

    @Override
    protected void onProgramCleared() {
        timeUniform = resolutionUniform = colorUniform = alphaUniform = scaleUniform = intensityUniform = fovUniform = cameraRightUniform = cameraUpUniform = cameraForwardUniform = null;
    }

    private void updateUniforms(float time, float width, float height) {
        set1f(timeUniform, time);
        set2f(resolutionUniform, width, height);

        var color = Config.getColor();
        if (color.getRGB() != 0) set3f(colorUniform, color.getRed() / 255.0F, color.getGreen() / 255.0F, color.getBlue() / 255.0F);

        set1f(alphaUniform, Config.getAlpha());
        set1f(speedUniform, Config.getSpeed());
        set1f(scaleUniform, Config.getScale());
        set1f(intensityUniform, Config.getIntensity());
        set1f(fovUniform, mc.options.getFov().getValue().floatValue());

        Camera camera = mc.gameRenderer.getCamera();
        camera.getRotation().transform(forward.set(0, 0, -1));
        camera.getRotation().transform(right.set(1, 0, 0));
        camera.getRotation().transform(up.set(0, 1, 0));

        set3f(cameraRightUniform, right.x, right.y, right.z);
        set3f(cameraUpUniform, up.x, up.y, up.z);
        set3f(cameraForwardUniform, forward.x, forward.y, forward.z);
    }

    private void set1f(GlUniform uniform, float value) {
        if (uniform != null) uniform.set(value);
    }

    private void set2f(GlUniform uniform, float x, float y) {
        if (uniform != null) uniform.set(x, y);
    }

    private void set3f(GlUniform uniform, float x, float y, float z) {
        if (uniform != null) uniform.set(x, y, z);
    }

    @Override
    public void reset() {
        super.reset();
        startTime = -1L;
    }
}
