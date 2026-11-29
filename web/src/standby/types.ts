import type { Context } from "../../../shared/layout";

/** Handed to a face while its slots are being arranged by touch. */
export interface SlotEditing {
  selected: number | null;
  select: (slot: number) => void;
  swap: (from: number, to: number) => void;
}

/** The home's context plus the choices made for the face being drawn. */
export type FaceContext = Context & {
  hide?: string[];
  art?: string;
  slots?: string[];
  tinted?: boolean;
  options?: Record<string, string>;
  editing?: SlotEditing;
};

/** What every standby face receives. A face is a pure view of these and the home's state. */
export interface StandbyProps {
  now: Date;
  context: FaceContext;
}
