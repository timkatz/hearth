import { mount } from "svelte";
// Bundled fonts, so screens without Apple's system fonts (the Fire tablet) get the same look.
import "@fontsource-variable/inter/index.css";
import "@fontsource-variable/nunito/wght.css";
import "./app.css";
import App from "./App.svelte";

mount(App, { target: document.getElementById("app")! });
