
package ru.w1nlord.w1nskyshader.screen;

import com.terraformersmc.modmenu.api.ConfigScreenFactory;
import com.terraformersmc.modmenu.api.ModMenuApi;
import net.minecraft.client.gui.DrawContext;
import net.minecraft.client.gui.screen.Screen;
import net.minecraft.client.gui.widget.ButtonWidget;
import net.minecraft.client.gui.widget.SliderWidget;
import net.minecraft.text.Text;
import ru.w1nlord.w1nskyshader.config.Config;
import ru.w1nlord.w1nskyshader.render.SkyRenderer;
import ru.w1nlord.w1nskyshader.render.shader.ShaderType;

import java.awt.Color;
import java.util.function.DoubleConsumer;
import java.util.function.DoubleSupplier;
import java.util.function.Supplier;

public final class ConfigScreen implements ModMenuApi {
    private static final Color[] COLORS = {
            Color.WHITE, Color.RED, Color.GREEN,
            Color.BLUE, Color.CYAN, Color.MAGENTA, Color.YELLOW
    };

    @Override
    public ConfigScreenFactory<?> getModConfigScreenFactory() {
        return SettingsScreen::new;
    }

    private static final class SettingsScreen extends Screen {
        private final Screen parent;

        private SettingsScreen(Screen parent) {
            super(Text.literal("W1nSkyShader"));
            this.parent = parent;
        }

        @Override
        protected void init() {
            int x = width / 2 - 100;
            int y = height / 2 - 85;

            addDrawableChild(ButtonWidget.builder(getEnabledText(), button -> {
                Config.setEnabled(!Config.isEnabled());
                if (!Config.isEnabled()) SkyRenderer.getInstance().reset();
                Config.save();
                button.setMessage(getEnabledText());
            }).dimensions(x, y, 200, 20).build());

            addDrawableChild(ButtonWidget.builder(getTypeText(), button -> {
                ShaderType[] types = ShaderType.values();
                Config.setType(types[(Config.getType().ordinal() + 1) % types.length]);
                Config.save();
                button.setMessage(getTypeText());
            }).dimensions(x, y + 25, 200, 20).build());

            addDrawableChild(ButtonWidget.builder(getColorText(), button -> {
                int next = 0;
                for (int i = 0; i < COLORS.length; i++) {
                    if (COLORS[i].getRGB() == Config.getColor().getRGB()) {
                        next = (i + 1) % COLORS.length;
                        break;
                    }
                }
                Config.setColor(COLORS[next]);
                Config.save();
                button.setMessage(getColorText());
            }).dimensions(x, y + 50, 200, 20).build());

            addSlider(x, y + 80, 0.3F, 1.0F, Config::getAlpha, v -> Config.setAlpha((float) v), this::getAlphaText);
            addSlider(x, y + 110, 1.0F, 20.0F, Config::getScale, v -> Config.setScale((float) v), this::getScaleText);
            addSlider(x, y + 140, 0.001F, 0.05F, Config::getIntensity, v -> Config.setIntensity((float) v), this::getIntensityText);
            addSlider(x, y + 165, 0.1F, 5.0F, Config::getSpeed, v -> Config.setSpeed((float) v), this::getSpeedText);

            addDrawableChild(ButtonWidget.builder(Text.translatable("gui.done"), button -> close())
                    .dimensions(x, y + 195, 200, 20).build());
        }

        private void addSlider(int x, int y, float min, float max, DoubleSupplier getter, DoubleConsumer setter, Supplier<Text> message) {
            addDrawableChild(new SliderWidget(x, y, 200, 20, message.get(), (getter.getAsDouble() - min) / (max - min)) {
                @Override
                protected void updateMessage() {
                    setMessage(message.get());
                }

                @Override
                protected void applyValue() {
                    setter.accept(min + value * (max - min));
                    Config.save();
                }
            });
        }

        private Text getEnabledText() {
            return Text.literal("Шейдер: " + (Config.isEnabled() ? "§aВключён" : "§cВыключен"));
        }

        private Text getTypeText() {
            return Text.literal("Режим: " + Config.getType().name());
        }

        private Text getColorText() {
            return Text.literal("Цвет: " + switch (Config.getColor().getRGB()) {
                case 0xFFFFFFFF -> "Белый";
                case 0xFFFF0000 -> "Красный";
                case 0xFF00FF00 -> "Зелёный";
                case 0xFF0000FF -> "Синий";
                case 0xFF00FFFF -> "Голубой";
                case 0xFFFF00FF -> "Пурпурный";
                case 0xFFFFFF00 -> "Жёлтый";
                default -> "Стандартный";
            });
        }

        private Text getAlphaText() {
            return Text.literal("Прозрачность: " + Math.round(Config.getAlpha() * 100) + "%");
        }

        private Text getScaleText() {
            return Text.literal("Размер: " + String.format("%.1f", Config.getScale()));
        }

        private Text getIntensityText() {
            return Text.literal("Сила: " + String.format("%.3f", Config.getIntensity()));
        }

        private Text getSpeedText() {
            return Text.literal("Скорость: " + String.format("%.1f", Config.getSpeed()));
        }

        @Override
        public void render(DrawContext context, int mouseX, int mouseY, float delta) {
            renderBackground(context, mouseX, mouseY, delta);
            super.render(context, mouseX, mouseY, delta);
            context.drawCenteredTextWithShadow(textRenderer, title, width / 2, height / 2 - 110, 0xFFFFFF);
        }

        @Override
        public void close() {
            client.setScreen(parent);
        }
    }
}
