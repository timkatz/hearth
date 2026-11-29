import { mount } from "svelte";
// Bundled fonts, so screens without Apple's system fonts (the Fire tablet) get the same look.
import "@fontsource-variable/inter/index.css";
import "@fontsource-variable/nunito/wght.css";
// Typefaces a standby face can be set in.
import "@fontsource-variable/fredoka/wght.css";
import "@fontsource-variable/fraunces/wght.css";
import "@fontsource-variable/roboto-slab/wght.css";
import "@fontsource-variable/jetbrains-mono/wght.css";
import "@fontsource-variable/oswald/wght.css";
import "./app.css";
import App from "./App.svelte";

mount(App, { target: document.getElementById("app")! });
