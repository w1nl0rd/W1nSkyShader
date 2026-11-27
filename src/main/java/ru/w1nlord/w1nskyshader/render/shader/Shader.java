
package ru.w1nlord.w1nskyshader.render.shader;

import net.minecraft.client.gl.GlUniform;
import net.minecraft.client.gl.ShaderProgram;
import net.minecraft.client.gl.ShaderProgramKey;
import ru.w1nlord.w1nskyshader.IMinecraft;

public abstract class Shader implements IMinecraft {
    private ShaderProgramKey key;
    private ShaderProgram program;

    protected Shader(ShaderProgramKey key) {
        this.key = key;
    }

    protected final boolean loadProgram() {
        try {
            ShaderProgram loaded = mc.getShaderLoader().getOrCreateProgram(key);
            if (loaded != program) {
                program = loaded;
                onProgramLoaded(loaded);
            }
            return program != null;
        } catch (Exception e) {
            program = null;
            onProgramCleared();
            return false;
        }
    }

    protected final void setKey(ShaderProgramKey key) {
        if (this.key.equals(key)) return;
        this.key = key;
        program = null;
        onProgramCleared();
    }

    protected final ShaderProgram getProgram() {
        return program;
    }

    protected final GlUniform getUniform(String name) {
        return program == null ? null : program.getUniform(name);
    }

    protected abstract void onProgramLoaded(ShaderProgram program);

    protected abstract void onProgramCleared();

    public void reset() {
        program = null;
        onProgramCleared();
    }
}
