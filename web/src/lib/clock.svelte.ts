// The current time, ticking once a second. Everything that shows time reads this.
export const clock = $state({ now: new Date() });

setInterval(() => (clock.now = new Date()), 1000);
