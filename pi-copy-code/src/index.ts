import { copyToClipboard, type ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { registerCopyCode } from "./copy-code.js";

export default function copyCodeExtension(pi: ExtensionAPI): void {
  registerCopyCode(pi, copyToClipboard);
}
