// One WebSocket to the server that reconnects by itself. No framework code in here.
import type { ClientMessage, ServerMessage } from "../../../shared/protocol";

export interface ConnectionHandlers {
  onOpen(): void;
  onClose(): void;
  onMessage(message: ServerMessage): void;
}

export class Connection {
  private socket: WebSocket | null = null;
  private attempt = 0;

  constructor(private handlers: ConnectionHandlers) {
    this.open();
  }

  private open() {
    const scheme = location.protocol === "https:" ? "wss" : "ws";
    const socket = new WebSocket(`${scheme}://${location.host}/ws`);
    this.socket = socket;
    socket.onopen = () => {
      this.attempt = 0;
      this.handlers.onOpen();
    };
    socket.onmessage = (event) => this.handlers.onMessage(JSON.parse(event.data));
    socket.onclose = () => {
      this.handlers.onClose();
      const delay = Math.min(10_000, 500 * 2 ** this.attempt++);
      setTimeout(() => this.open(), delay);
    };
  }

  /** Returns false when the socket is down and the message was not sent. */
  send(message: ClientMessage): boolean {
    if (this.socket?.readyState !== WebSocket.OPEN) return false;
    this.socket.send(JSON.stringify(message));
    return true;
  }
}
