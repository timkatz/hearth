import type { Context } from "../../../shared/layout";

/** What every standby face receives. A face is a pure view of these and the home's state. */
export interface StandbyProps {
  now: Date;
  context: Context;
}
