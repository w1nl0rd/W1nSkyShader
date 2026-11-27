package ru.w1nlord.w1nskyshader.mixin;

import com.llamalad7.mixinextras.injector.ModifyExpressionValue;
import net.minecraft.client.render.DimensionEffects;
import net.minecraft.client.render.RenderPass;
import net.minecraft.client.render.WorldRenderer;
import net.minecraft.world.World;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;
import ru.w1nlord.w1nskyshader.IMinecraft;
import ru.w1nlord.w1nskyshader.config.Config;
import ru.w1nlord.w1nskyshader.render.SkyRenderer;

@Mixin(WorldRenderer.class)
public class WorldRendererMixin implements IMinecraft {
    @Redirect(method = "renderSky", at = @At(value = "INVOKE", target = "Lnet/minecraft/client/render/RenderPass;setRenderer(Ljava/lang/Runnable;)V"))
    private void replaceSkyRenderer(RenderPass renderPass, Runnable vanillaRenderer) {
        renderPass.setRenderer(Config.isEnabled() ? SkyRenderer.getInstance()::update11 : vanillaRenderer);
    }

    @ModifyExpressionValue(method = "render", at = @At(value = "INVOKE", target = "Lnet/minecraft/client/render/DimensionEffects;useThickFog(II)Z"))
    private boolean allowSkyInNether(boolean original) {
        return (mc.world == null || mc.world.getRegistryKey() != World.NETHER || !Config.isEnabled()) && original;
    }

    @ModifyExpressionValue(method = "render", at = @At(value = "INVOKE", target = "Lnet/minecraft/client/gui/hud/BossBarHud;shouldThickenFog()Z"))
    private boolean allowSkyInEnd(boolean original) {
        return (mc.world == null || mc.world.getRegistryKey() != World.END || !Config.isEnabled()) && original;
    }

    @ModifyExpressionValue(method = "renderSky", at = @At(value = "FIELD", target = "Lnet/minecraft/client/render/DimensionEffects$SkyType;NONE:Lnet/minecraft/client/render/DimensionEffects$SkyType;"))
    private DimensionEffects.SkyType allowNetherSky(DimensionEffects.SkyType original) {
        return mc.world != null && mc.world.getRegistryKey() == World.NETHER && Config.isEnabled() ? DimensionEffects.SkyType.NORMAL : original;
    }
}