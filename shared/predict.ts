// The state an entity should end up in after an action. The client uses it to update the
// screen before Home Assistant confirms; the mock source uses it as its whole behaviour.
// Returns null when the outcome can't be predicted, in which case the client just waits.
import type { Entity } from "./protocol";

export function predict(
  entity: Entity,
  domain: string,
  service: string,
  data: Record<string, unknown> = {},
): Entity | null {
  const set = (state: string, attributes: Record<string, unknown> = {}): Entity => ({
    ...entity,
    state,
    attributes: { ...entity.attributes, ...attributes },
  });

  switch (`${domain}.${service}`) {
    case "light.toggle":
      return set(entity.state === "on" ? "off" : "on");
    case "light.turn_on":
      return set("on", typeof data.brightness === "number" ? { brightness: data.brightness } : {});
    case "light.turn_off":
      return set("off");
    case "lock.lock":
      return set("locked");
    case "lock.unlock":
      return set("unlocked");
    case "cover.open_cover":
      return set("open");
    case "cover.close_cover":
      return set("closed");
    case "climate.set_temperature":
      return typeof data.temperature === "number" ? set(entity.state, { temperature: data.temperature }) : null;
    case "fan.set_percentage":
      return typeof data.percentage === "number" ? set(data.percentage > 0 ? "on" : "off", { percentage: data.percentage }) : null;
    case "climate.set_hvac_mode":
      return typeof data.hvac_mode === "string" ? set(data.hvac_mode) : null;
    case "media_player.volume_set":
      return typeof data.volume_level === "number" ? set(entity.state, { volume_level: data.volume_level }) : null;
    case "fan.set_preset_mode":
      return typeof data.preset_mode === "string" ? set("on", { preset_mode: data.preset_mode }) : null;
    case "fan.oscillate":
      return typeof data.oscillating === "boolean" ? set(entity.state, { oscillating: data.oscillating }) : null;
    case "fan.toggle":
      return set(entity.state === "on" ? "off" : "on");
    case "vacuum.start":
      return set("cleaning");
    case "vacuum.pause":
      return set("paused");
    case "vacuum.return_to_base":
      return set("returning");
    case "media_player.media_play_pause":
      return set(entity.state === "playing" ? "paused" : "playing");
    default:
      return null;
  }
}
