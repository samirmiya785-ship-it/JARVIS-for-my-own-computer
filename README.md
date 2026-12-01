# JARVIS for My Own Computer (Nirfaa)

Nirfaa is a Windows voice-controlled desktop assistant. It uses Windows speech recognition locally for continuous wake-word and command detection, then sends recognized commands to Google Gemini for conversation and selected computer actions.

## What it can do

- Wake only when directly addressed with **“Hey Nirfaa”** and return to standby when told **“go to sleep”** or **“standby.”**
- Open applications, files, folders, and URLs.
- Search for files through the bundled C helper (`core.exe`, built from `core.c`).
- Close applications, type text into the currently focused window, and run Windows shell commands.
- Speak responses using Windows text-to-speech, preferring an installed female voice.
- Use English-only speech recognition and responses.

Windows' installed `en-US` speech recognizer handles speech locally and continuously. Gemini is used only after wake-up; the default chat model is `gemini-4-hydrogen`, which supports function calling and is designed for agentic workflows. Set `GEMINI_CHAT_MODEL` in `.env` to select another model your API key can access. Windows PowerShell hosts local recognition and speech synthesis.

## Requirements

- Windows with PowerShell, Node.js, and a working microphone.
- Internet access and a Google Gemini API key.
- Microphone access enabled in Windows, with the intended input device selected.

## Setup and run

1. Install the Node.js dependencies:

   ```powershell
   npm install
   ```

2. Create a `.env` file in the project root:

   ```text
   GEMINI_API_KEY=your_gemini_api_key
   ```

   Keep the key private; `.env` is ignored by Git.

3. Start Nirfaa from the project directory:

   ```powershell
   node .\nirfaa.js
   ```

   To keep Nirfaa running without opening VS Code, run `.\start_nirfaa.vbs` to launch it hidden. To have it start automatically whenever you sign in to Windows, install a Startup shortcut once:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\setup_startup.ps1
   ```

   Nirfaa then runs in the background and listens for its wake phrase while you are signed in. To remove automatic startup, run `powershell -ExecutionPolicy Bypass -File .\setup_startup.ps1 -Remove`. Use `node .\nirfaa.js` in a terminal when troubleshooting so you can see errors and local recognition status.

4. Say **“Hey Nirfaa”**, then give commands until you say **“go to sleep”** or **“standby.”** You can also combine wake-up and a command, for example **“Hey Nirfaa, open Notepad.”**

## Project files

| File | Purpose |
| --- | --- |
| `nirfaa.js` | Wake/standby behavior, Gemini chat, and tool dispatch |
| `voice.js` | Local speech listener orchestration and Windows TTS |
| `voice_listener.ps1` | Continuous Windows on-device speech recognition |
| `test.ps1` | Records a WAV microphone clip for manual microphone testing |
| `os_actions.js` | Opens targets and implements desktop actions |
| `bridge.js` | Calls the C helper for file search |
| `core.c` / `core.exe` | C file-search helper |
| `start_nirfaa.vbs` | Hidden Windows launcher |
| `setup_startup.ps1` | Installs or removes automatic startup at Windows sign-in |

## Recent improvements

- Replaced cloud-polled three-second audio clips with continuous local speech recognition, reducing latency and keeping standby audio on the device.
- Tightened wake-up to the explicit **“Hey Nirfaa”** phrase and made commands work in the active session until standby.
- Upgraded conversation and tool selection to Gemini 4 Hydrogen by default.
- Made application launching use Windows app/path handling, return promptly, and report failures instead of silently claiming success.
- Made the launcher use its own folder and removed an automatic file-open test that ran when the C helper was imported.

## Notes

- Standby audio is recognized locally by Windows and is not sent to Google or saved to a recording file. While awake, recognized commands and chat history are sent to Gemini; audio itself remains local.
- Speech recognition is paused while Nirfaa speaks to avoid reacting to its own voice.
- The `runShell` action can execute Windows shell commands. Use it only on a trusted machine and protect the API key.
