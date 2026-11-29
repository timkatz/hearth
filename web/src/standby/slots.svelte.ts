// The drag in progress while a face's slots are being arranged. One editor is open at a time,
// so one shared record is enough.
export const slotDrag = $state({ from: null as number | null, over: null as number | null });
