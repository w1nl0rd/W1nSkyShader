
package ru.w1nlord.w1nskyshader.render;

import com.mojang.blaze3d.systems.ProjectionType;
import com.mojang.blaze3d.systems.RenderSystem;
import lombok.Getter;
import net.minecraft.client.gl.ShaderProgram;
import net.minecraft.client.render.BufferBuilder;
import net.minecraft.client.render.BufferRenderer;
import net.minecraft.client.render.Tessellator;
import net.minecraft.client.render.VertexFormat.DrawMode;
import net.minecraft.client.render.VertexFormats;
import org.joml.Matrix4f;
import ru.w1nlord.w1nskyshader.IMinecraft;
import ru.w1nlord.w1nskyshader.render.shader.impl.SkyShader;

public final class SkyRenderer implements IMinecraft {
    @Getter
    private static final SkyRenderer instance = new SkyRenderer();

    private final SkyShader shader = new SkyShader();
    private final Matrix4f previousProjection = new Matrix4f();
    private final Matrix4f orthographicProjection = new Matrix4f();
    private final Matrix4f quadMatrix = new Matrix4f();

    private SkyRenderer() {}

    public void update11() {
        if (mc.player == null || mc.world == null) return;
        renderShader();
    }

    private void renderShader() {
        float width = mc.getWindow().getFramebufferWidth();
        float height = mc.getWindow().getFramebufferHeight();

        if (width <= 0 || height <= 0 || !shader.prepare(width, height)) return;

        previousProjection.set(RenderSystem.getProjectionMatrix());

        try {
            RenderSystem.setProjectionMatrix(orthographicProjection, ProjectionType.ORTHOGRAPHIC);
            RenderSystem.enableBlend();
            RenderSystem.defaultBlendFunc();
            RenderSystem.disableDepthTest();
            RenderSystem.depthMask(false);
            RenderSystem.disableCull();

            ShaderProgram program = shader.getLoadedProgram();
            RenderSystem.setShader(program);

            drawFullscreenQuad();
        } finally {
            RenderSystem.depthMask(true);
            RenderSystem.enableCull();
            RenderSystem.enableDepthTest();
            RenderSystem.disableBlend();
            RenderSystem.setProjectionMatrix(previousProjection, ProjectionType.PERSPECTIVE);
        }
    }

    private void drawFullscreenQuad() {
        BufferBuilder buffer = Tessellator.getInstance().begin(DrawMode.QUADS, VertexFormats.POSITION);
        buffer.vertex(quadMatrix, -1, -1, 0);
        buffer.vertex(quadMatrix, 1, -1, 0);
        buffer.vertex(quadMatrix, 1, 1, 0);
        buffer.vertex(quadMatrix, -1, 1, 0);
        BufferRenderer.drawWithGlobalProgram(buffer.end());
    }

    public void reset() {
        shader.reset();
    }
}
