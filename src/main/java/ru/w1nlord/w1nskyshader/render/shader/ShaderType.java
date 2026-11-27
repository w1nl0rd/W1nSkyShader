package ru.w1nlord.w1nskyshader.render.shader;

import lombok.Getter;
import net.minecraft.client.gl.Defines;
import net.minecraft.client.gl.ShaderProgramKey;
import net.minecraft.client.render.VertexFormats;
import net.minecraft.util.Identifier;

@Getter
public enum ShaderType {
    SYSTEM_NEBULA("Туманность (System)", "systemdlc/nebula/nebula"),
    SYSTEM_AURORA("Сияние (System)", "systemdlc/aurora/aurora"),
    SYSTEM_STARS("Звёзды (System)", "systemdlc/stars/stars"),
    SYSTEM_PLASMA("Плазма (System)", "systemdlc/plasma/plasma"),
    SYSTEM_NEON("Неон (System)", "systemdlc/neon/neon"),

    PULSE_NEBULA("Туманность (Pulse)", "pulsevisuals/nebula/nebula"),
    PULSE_AURORA("Сияние (Pulse)", "pulsevisuals/aurora/aurora"),
    PULSE_SPACE("Космос (Pulse)", "pulsevisuals/space/space"),
    PULSE_LAVA("Лава (Pulse)", "pulsevisuals/lava/lava"),
    PULSE_BLACKHOLE("Чёрная дыра (Pulse)", "pulsevisuals/blackhole/blackhole"),
    PULSE_GALAXY("Галактика (Pulse)", "pulsevisuals/galaxy/galaxy"),
    PULSE_SUNSET("Рассвет (Pulse)", "pulsevisuals/sunset/sunset"),

    LINES("Линии (Custom)", "custom/lines/lines");

    private final String name;
    private final ShaderProgramKey key;

    ShaderType(String name, String path) {
        this.name = name;
        this.key = new ShaderProgramKey(Identifier.ofVanilla("core/" + path), VertexFormats.POSITION, Defines.EMPTY);
    }
}