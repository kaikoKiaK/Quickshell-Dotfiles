function fetchModels(root) {
    const xhr = new XMLHttpRequest();
    xhr.open("GET", "http://127.0.0.1:11434/api/tags");
    xhr.onreadystatechange = function () {
        if (xhr.readyState === XMLHttpRequest.DONE && xhr.status === 200) {
            try {
                const response = JSON.parse(xhr.responseText);
                const names = response.models.map(m => m.name);
                root.availableModels = names;
                if (names.indexOf(root.modelName) === -1 && names.length > 0) {
                    root.modelName = names[0];
                }
            } catch (e) {
                console.log("Failed to parse model list:", e);
            }
        }
    };
    xhr.send();
}

function clearChat(chatModel) {
    chatModel.clear();
}

function focusInput(inputField) {
    inputField.forceActiveFocus();
}

function parseSegments(msgText) {
    const segments = [];
    const fence = "```";
    let index = 0;

    while (index < msgText.length) {
        const open = msgText.indexOf(fence, index);
        if (open === -1) {
            segments.push({
                type: "text",
                content: msgText.slice(index)
            });
            break;
        }

        if (open > index) {
            segments.push({
                type: "text",
                content: msgText.slice(index, open)
            });
        }

        // The language runs from the opening fence to the end of that line.
        const langStart = open + fence.length;
        const newline = msgText.indexOf("\n", langStart);
        const language = (newline === -1 ? msgText.slice(langStart) : msgText.slice(langStart, newline)).trim();
        const contentStart = newline === -1 ? msgText.length : newline + 1;

        const close = msgText.indexOf(fence, contentStart);
        if (close === -1) {
            // Fence still open (the answer is streaming): show what we have
            // as a code block instead of raw ``` markers.
            segments.push({
                type: "code",
                language: language,
                content: msgText.slice(contentStart).replace(/\n$/, "")
            });
            break;
        }

        segments.push({
            type: "code",
            language: language,
            content: msgText.slice(contentStart, close).replace(/\n$/, "")
        });
        index = close + fence.length;
    }

    if (segments.length === 0) {
        segments.push({
            type: "text",
            content: msgText
        });
    }

    return segments;
}

function buildHistory(chatModel) {
    let history = [];
    for (let i = 0; i < chatModel.count; i++) {
        let m = chatModel.get(i);
        history.push({
            role: m.msgRole,
            content: m.msgText
        });
    }
    return history;
}

function sendMessage(userText, root, chatModel, inputField) {
    if (userText.trim().length === 0 || root.waitingForResponse)
        return;
    chatModel.append({
        msgRole: "user",
        msgText: userText,
        msgDone: true
    });
    const historyForRequest = buildHistory(chatModel);
    chatModel.append({
        msgRole: "assistant",
        msgText: "",
        msgDone: false
    });
    const assistantIndex = chatModel.count - 1;
    root.waitingForResponse = true;

    let accumulatedText = "";
    let processedLength = 0;
    let pending = ""; // incomplete line carried over between reads
    let committedText = "";
    let streamError = "";
    let streamDone = false;

    const xhr = new XMLHttpRequest();

    const handleChunk = function (chunk) {
        if (chunk.error) {
            streamError = String(chunk.error);
            return;
        }
        if (chunk.message && chunk.message.content)
            accumulatedText += chunk.message.content;
        if (chunk.done)
            streamDone = true;
    };

    const parseLine = function (line) {
        let payload = line.trim();
        // Accept both Ollama's NDJSON and SSE-style "data:" prefixes.
        if (payload.indexOf("data:") === 0)
            payload = payload.substring(5).trim();
        if (payload.length === 0 || payload === "[DONE]")
            return;
        try {
            handleChunk(JSON.parse(payload));
        } catch (e) {
            console.warn("Ollama stream: could not parse line:", payload);
        }
    };

    // Only consume complete lines; whatever follows the last newline is a
    // partial JSON object and must survive until the next read.
    const consume = function (flush) {
        pending += xhr.responseText.substring(processedLength);
        processedLength = xhr.responseText.length;

        let newline = pending.indexOf("\n");
        while (newline !== -1) {
            const line = pending.substring(0, newline);
            pending = pending.substring(newline + 1);
            if (line.trim().length > 0)
                parseLine(line);
            newline = pending.indexOf("\n");
        }

        // The last line of a response has no trailing newline.
        if (flush && pending.trim().length > 0) {
            parseLine(pending);
            pending = "";
        }
    };

    const commit = function () {
        if (accumulatedText === committedText)
            return;
        committedText = accumulatedText;
        chatModel.set(assistantIndex, {
            msgRole: "assistant",
            msgText: accumulatedText,
            msgDone: false
        });
    };

    xhr.open("POST", root.ollamaUrl);
    xhr.setRequestHeader("Content-Type", "application/json");

    xhr.onreadystatechange = function () {
        if (xhr.readyState === XMLHttpRequest.LOADING) {
            consume(false);
            commit();
            return;
        }

        if (xhr.readyState !== XMLHttpRequest.DONE)
            return;

        consume(true);
        root.waitingForResponse = false;

        let text = accumulatedText;
        if (streamError.length > 0) {
            text = text.length > 0 ? text + "\n\n" + streamError : streamError;
        } else if (!streamDone && xhr.status !== 200 && text.length === 0) {
            text = xhr.status === 0
                ? "Could not reach Ollama. Is `ollama serve` running?"
                : "Error reaching Ollama (status " + xhr.status + "). Is `ollama serve` running?";
        }

        chatModel.set(assistantIndex, {
            msgRole: "assistant",
            msgText: text,
            msgDone: true
        });
    };

    xhr.send(JSON.stringify({
        model: root.modelName,
        messages: historyForRequest,
        stream: true,
        think: false
    }));
}
