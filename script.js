document.addEventListener('DOMContentLoaded', () => {
    const app = document.getElementById('app');
    const prankOutput = document.getElementById('prank-output');
    const successMessage = document.getElementById('success-message');

    // Core Logic Variables
    const exitCode = 'pippo';
    const phrase = 'scemo chi legge '; // The phrase to type out
    let keyBuffer = []; // Check last 10 visuals if needed, but we need strictly the last keys for the code
    let phraseIndex = 0; // To track where we are in the prank phrase
    let isLocked = true;

    // Config
    const BUFFER_SIZE = 10;

    // Sound effect (optional, simulated with visual feedback for now)

    document.addEventListener('keydown', (e) => {
        if (!isLocked) return;

        // Ignore modifier keys to prevent messing up the logic too much
        if (['Shift', 'Control', 'Alt', 'Meta', 'CapsLock'].includes(e.key)) {
            return;
        }

        // Add key to buffer
        // Note: checking strictly the key value. 
        // We'll store the lowercased version to match 'pippo' easily if case-insensitive
        keyBuffer.push(e.key.toLowerCase());

        // Maintain buffer size
        if (keyBuffer.length > BUFFER_SIZE) {
            keyBuffer.shift();
        }

        // Logic 1: Check for Exit Code
        // We check if the end of the buffer matches the exit code
        const sequence = keyBuffer.join('');
        if (sequence.endsWith(exitCode)) {
            unlockSystem();
            return;
        }

        // Logic 2: Prank Output
        // Regardless of what they type, we output the next char of the phrase
        const charToShow = phrase[phraseIndex % phrase.length];

        const span = document.createElement('span');
        span.textContent = charToShow;
        prankOutput.appendChild(span);

        phraseIndex++;

        // Auto-scroll logic if it gets too long?
        // Let's just keep the last 15 chars visible in the UI to prevent overflow/mess
        if (prankOutput.childNodes.length > 20) {
            prankOutput.removeChild(prankOutput.firstChild);
        }
    });

    function unlockSystem() {
        isLocked = false;
        app.classList.add('unlocked');
        successMessage.classList.remove('hidden');

        // Optional: Trigger confetti or sound here
        console.log('System Unlocked!');
    }
});
