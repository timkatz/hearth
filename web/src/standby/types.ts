import type { Context } from "../../../shared/layout";

/** The home's context plus the choices made for the face being drawn. */
export type FaceContext = Context & { hide?: string[]; art?: string; slots?: string[]; tinted?: boolean };

/** What every standby face receives. A face is a pure view of these and the home's state. */
export interface StandbyProps {
  now: Date;
  context: FaceContext;
}
