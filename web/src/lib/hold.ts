// Press and hold. Used for actions that should not fire on a stray tap (unlocking a door)
// and for opening the standby face gallery. While held, the element has the `holding`
// class and a --hold-ms variable so CSS can show progress.
export interface HoldOptions {
  ms?: number;
  onhold: () => void;
  /** Fires on release when the hold did not complete and the finger did not move. */
  ontap?: () => void;
}

const MOVE_TOLERANCE_PX = 12;

export function hold(node: HTMLElement, options: HoldOptions) {
  let timer: ReturnType<typeof setTimeout> | undefined;
  let startX = 0;
  let startY = 0;
  let state: "idle" | "down" | "held" | "moved" = "idle";

  function clear() {
    clearTimeout(timer);
    node.classList.remove("holding");
  }

  function down(event: PointerEvent) {
    state = "down";
    startX = event.clientX;
    startY = event.clientY;
    node.style.setProperty("--hold-ms", `${options.ms ?? 600}ms`);
    node.classList.add("holding");
    timer = setTimeout(() => {
      state = "held";
      clear();
      options.onhold();
    }, options.ms ?? 600);
  }

  function move(event: PointerEvent) {
    if (state !== "down") return;
    if (Math.hypot(event.clientX - startX, event.clientY - startY) > MOVE_TOLERANCE_PX) {
      state = "moved";
      clear();
    }
  }

  function up() {
    const wasDown = state === "down";
    state = "idle";
    clear();
    if (wasDown) options.ontap?.();
  }

  function cancel() {
    state = "idle";
    clear();
  }

  const noMenu = (event: Event) => event.preventDefault();
  node.addEventListener("pointerdown", down);
  node.addEventListener("pointermove", move);
  node.addEventListener("pointerup", up);
  node.addEventListener("pointercancel", cancel);
  node.addEventListener("pointerleave", cancel);
  node.addEventListener("contextmenu", noMenu);

  return {
    update(next: HoldOptions) {
      options = next;
    },
    destroy() {
      clear();
      node.removeEventListener("pointerdown", down);
      node.removeEventListener("pointermove", move);
      node.removeEventListener("pointerup", up);
      node.removeEventListener("pointercancel", cancel);
      node.removeEventListener("pointerleave", cancel);
      node.removeEventListener("contextmenu", noMenu);
    },
  };
}
