const path = require("path");
const fs = require("fs");
const { spawn, execFile } = require("child_process");
const readline = require("readline");

const envPath = [path.join(__dirname, ".env"), path.join(__dirname, "..", ".env")].find(fs.existsSync);
require("dotenv").config(envPath ? { path: envPath } : undefined);
const LISTENER_SCRIPT = path.join(__dirname, "voice_listener.ps1");

function speak(text) {
  return new Promise((resolve) => {
    const cleanText = text.replace(/[*_#`]/g, "");
    const encodedText = Buffer.from(cleanText, "utf8").toString("base64");
    const ps = `
            Add-Type -AssemblyName System.Speech;
            $text = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('${encodedText}'));
            $synth = New-Object System.Speech.Synthesis.SpeechSynthesizer;
            $englishVoices = $synth.GetInstalledVoices() | Where-Object {
                $_.VoiceInfo.Culture.Name -like 'en-*'
            };
            $femaleVoice = $englishVoices | Where-Object {
                $_.VoiceInfo.Gender -eq [System.Speech.Synthesis.VoiceGender]::Female
            } | Select-Object -First 1;
            $englishVoice = $femaleVoice;
            if (-not $englishVoice) { $englishVoice = $englishVoices | Select-Object -First 1; }
            if ($englishVoice) { $synth.SelectVoice($englishVoice.VoiceInfo.Name); }
            $synth.Rate = 2;
            $synth.Speak($text);
        `.replace(/\n/g, " ");

    execFile("powershell.exe", ["-NoProfile", "-Command", ps], { windowsHide: true }, (error, stdout, stderr) => {
      if (error) {
        console.error("\n[TTS Error]:", stderr.trim() || error.message);
      }
      resolve();
    });
  });
}

async function startListening(onUtterance) {
  if (process.platform !== "win32") {
    throw new Error("Continuous local speech recognition requires Windows.");
  }
  if (typeof onUtterance !== "function") {
    throw new TypeError("An utterance handler is required.");
  }

  const listener = spawn(
    "powershell.exe",
    ["-NoLogo", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", LISTENER_SCRIPT],
    { cwd: __dirname, windowsHide: true, stdio: ["pipe", "pipe", "pipe"] },
  );
  const output = readline.createInterface({ input: listener.stdout, crlfDelay: Infinity });
  let stderr = "";
  let ready = false;
  let stopping = false;
  let intentionalStop = false;
  let resolveReady;
  let rejectReady;
  const readyPromise = new Promise((resolve, reject) => {
    resolveReady = resolve;
    rejectReady = reject;
  });
  const timeout = setTimeout(() => {
    rejectReady(new Error("Timed out while starting the local speech recognizer."));
  }, 15000);

  listener.stderr.setEncoding("utf8");
  listener.stderr.on("data", (chunk) => {
    stderr = (stderr + chunk).slice(-4096);
  });
  output.on("line", (line) => {
    let event;
    try {
      event = JSON.parse(line);
    } catch (error) {
      console.error("[Voice Error] Invalid listener output:", line);
      return;
    }

    if (event.type === "ready") {
      ready = true;
      clearTimeout(timeout);
      console.log(`[Mic] Local speech recognition is ready (${event.culture}).`);
      resolveReady();
    } else if (event.type === "utterance" && typeof event.text === "string" && event.text.trim()) {
      onUtterance(event.text.trim());
    }
  });
  listener.once("error", (error) => {
    clearTimeout(timeout);
    if (ready) {
      console.error("[Voice Error]:", error.message);
    } else {
      rejectReady(error);
    }
  });
  listener.once("close", (code) => {
    clearTimeout(timeout);
    stopping = true;
    if (!ready) {
      rejectReady(new Error(stderr.trim() || `Local speech recognizer exited with code ${code}.`));
    } else if (!intentionalStop || code !== 0) {
      console.error("[Voice Error]", stderr.trim() || `Local speech recognizer exited with code ${code}.`);
    }
  });

  try {
    await readyPromise;
  } catch (error) {
    listener.kill();
    throw error;
  }

  return {
    pause() {
      if (!stopping) listener.stdin.write("pause\n");
    },
    resume() {
      if (!stopping) listener.stdin.write("resume\n");
    },
    stop() {
      if (!stopping) {
        stopping = true;
        intentionalStop = true;
        listener.stdin.end("stop\n");
      }
    },
  };
}

module.exports = { speak, startListening };
