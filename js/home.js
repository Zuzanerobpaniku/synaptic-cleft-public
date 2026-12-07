(() => {
    "use strict";

    const canvas = document.getElementById("home-canvas");

    if (!canvas) {
        console.warn("HOME: Canvas not found.");
        return;
    }

    const ctx = canvas.getContext("2d");

    if (!ctx) {
        console.warn("HOME: Canvas context unavailable.");
        return;
    }

    // ======================================
    // 01 CONFIGURATION
    // ======================================

    const CONFIG = {
        neuronCount: 24,
        primaryBranches: 8,
        branchSegments: 14,
        branchDepth: 2,
        branchLength: 0.145,

        movementAmplitude: 8,
        movementFrequency: 0.35,
        organicAmplitude: 3,

        connectionDistance: 0.18,
        maxConnections: 3,
        connectionSpeed: 0.8,

        signalSpeed: 0.24,
        signalSize: 1.5,

        pointerRadius: 145,
        pointerStrength: 12,

        lineWidth: 0.65,
        maxDPR: 2,

        seed: 12781
    };

    const PALETTE = [
        "#3A86FF",
        "#7B2CBF",
        "#00C853",
        "#FFC81E",
        "#FF8C42",
        "#E63946",
        "#00C9C8",
        "#E052A0"
    ];

    const TAU = Math.PI * 2;

    let width = 0;
    let height = 0;
    let dpr = 1;

    let raf = 0;
    let running = false;
    let lastTime = 0;
    let time = 0;

    let fps = 0;
    let frameCounter = 0;
    let fpsTimer = 0;

    let neurons = [];
    let connections = new Map();

    let seed = CONFIG.seed;

    const pointer = {
        x: -10000,
        y: -10000,
        active: false
    };

    const reducedMotion = window.matchMedia(
        "(prefers-reduced-motion: reduce)"
    );

    // ======================================
    // 02 DETERMINISTIC RANDOM
    // ======================================

    function random() {
        seed = (
            Math.imul(seed, 1664525) + 1013904223
        ) >>> 0;

        return seed / 4294967296;
    }

    function range(min, max) {
        return min + random() * (max - min);
    }

    function clamp(v, min, max) {
        return Math.max(min, Math.min(max, v));
    }

    function distance(ax, ay, bx, by) {
        return Math.hypot(ax - bx, ay - by);
    }

    // ======================================
    // 03 BRANCH TOPOLOGY
    // ======================================

    function createBranch(angle, length, depth) {

        const branch = {
            angle,
            length,
            phase: range(0, TAU),
            curvature: range(-0.9, 0.9),
            frequency: range(0.7, 1.8),
            depth,
            children: [],
            points: []
        };

        if (depth < CONFIG.branchDepth) {

            const count = depth === 0 ? 2 : 1;

            for (let i = 0; i < count; i++) {

                const side = i % 2 === 0 ? 1 : -1;

                branch.children.push({
                    attachment: range(0.45, 0.9),

                    branch: createBranch(
                        side * range(0.35, 1.15),
                        length * range(0.35, 0.58),
                        depth + 1
                    )
                });
            }
        }

        return branch;
    }

    // ======================================
    // 04 NEURON GENERATION
    // ======================================

    function generateNeurons() {

        seed = CONFIG.seed;
        neurons = [];
        connections.clear();

        const mobile = width < 700;

        const count = mobile
            ? 16
            : CONFIG.neuronCount;

        for (let i = 0; i < count; i++) {

            const n = {
                id: i,

                homeX: mobile
                    ? range(0.15, 0.88)
                    : range(0.54, 0.94),

                homeY: range(0.10, 0.90),

                x: 0,
                y: 0,

                phase: range(0, TAU),
                frequency: range(0.6, 1.4),

                radius: range(1.7, 3.4),
                color: PALETTE[i % PALETTE.length],

                activity: 0,
                branches: []
            };

            const branchCount = mobile
                ? 6
                : CONFIG.primaryBranches;

            for (let b = 0; b < branchCount; b++) {

                const angle =
                    b / branchCount * TAU +
                    range(-0.35, 0.35);

                n.branches.push(
                    createBranch(
                        angle,
                        range(0.5, 1.2),
                        0
                    )
                );
            }

            neurons.push(n);
        }
    }

    // ======================================
    // 05 RESIZE
    // ======================================

    function resize() {

        const rect = canvas.getBoundingClientRect();

        if (rect.width < 2 || rect.height < 2) {
            return false;
        }

        const nextWidth = rect.width;
        const nextHeight = rect.height;

        const nextDPR = Math.min(
            window.devicePixelRatio || 1,
            CONFIG.maxDPR
        );

        if (
            width === nextWidth &&
            height === nextHeight &&
            dpr === nextDPR &&
            neurons.length
        ) {
            return true;
        }

        width = nextWidth;
        height = nextHeight;
        dpr = nextDPR;

        canvas.width = Math.round(width * dpr);
        canvas.height = Math.round(height * dpr);

        ctx.setTransform(dpr, 0, 0, dpr, 0, 0);

        generateNeurons();

        return true;
    }

    // ======================================
    // 06 NEURON MOVEMENT
    // ======================================

    function updateNeurons(t) {

        const motion = reducedMotion.matches ? 0 : 1;

        for (const n of neurons) {

            const hx = n.homeX * width;
            const hy = n.homeY * height;

            const phase =
                t *
                CONFIG.movementFrequency *
                n.frequency +
                n.phase;

            n.x = hx +
                Math.sin(phase) *
                CONFIG.movementAmplitude *
                motion;

            n.y = hy +
                Math.cos(phase * 0.83) *
                CONFIG.movementAmplitude *
                motion;

            n.activity = 0;

            if (pointer.active) {

                const dx = pointer.x - n.x;
                const dy = pointer.y - n.y;

                const d = Math.hypot(dx, dy);

                const influence = Math.exp(
                    -d * d /
                    (CONFIG.pointerRadius ** 2)
                );

                n.activity = influence;

                if (d > 1) {

                    n.x += dx / d *
                        influence *
                        CONFIG.pointerStrength *
                        motion;

                    n.y += dy / d *
                        influence *
                        CONFIG.pointerStrength *
                        motion;
                }
            }
        }
    }

    // ======================================
    // 07 ORGANIC BRANCH GEOMETRY
    // ======================================

    function updateBranch(
        branch, x, y, parentAngle, t
    ) {

        const baseAngle =
            parentAngle + branch.angle;

        const length =
            Math.min(width, height) *
            CONFIG.branchLength *
            branch.length;

        const count = CONFIG.branchSegments;

        const organic = reducedMotion.matches
            ? 0
            : CONFIG.organicAmplitude;

        for (let i = 0; i <= count; i++) {

            const u = i / count;

            const angle =
                baseAngle +
                branch.curvature * u;

            const wave = Math.sin(
                u * 9 +
                t * branch.frequency * 0.6 +
                branch.phase
            ) * organic * u;

            const px =
                x +
                Math.cos(angle) * length * u -
                Math.sin(angle) * wave;

            const py =
                y +
                Math.sin(angle) * length * u +
                Math.cos(angle) * wave;

            if (!branch.points[i]) {
                branch.points[i] = { x: px, y: py };
            } else {
                branch.points[i].x = px;
                branch.points[i].y = py;
            }
        }

        for (const child of branch.children) {

            const index = clamp(
                Math.round(child.attachment * count),
                1,
                count
            );

            const p = branch.points[index];
            const previous = branch.points[index - 1];

            const tangent = Math.atan2(
                p.y - previous.y,
                p.x - previous.x
            );

            updateBranch(
                child.branch,
                p.x,
                p.y,
                tangent,
                t
            );
        }
    }

    // ======================================
    // 08 DRAW BRANCHES
    // ======================================

    function drawBranch(branch, neuron) {

        ctx.strokeStyle = neuron.color;

        ctx.lineWidth =
            CONFIG.lineWidth /
            (1 + branch.depth * 0.35);

        ctx.globalAlpha = clamp(
            0.38 -
            branch.depth * 0.08 +
            neuron.activity * 0.38,
            0,
            1
        );

        ctx.beginPath();

        for (let i = 0; i < branch.points.length; i++) {

            const p = branch.points[i];

            if (i === 0) {
                ctx.moveTo(p.x, p.y);
            } else {
                ctx.lineTo(p.x, p.y);
            }
        }

        ctx.stroke();

        for (const child of branch.children) {
            drawBranch(child.branch, neuron);
        }
    }

    // ======================================
    // 09 SIGNAL PROPAGATION
    // ======================================

    function drawSignal(points, progress, color, size) {

        if (points.length < 2) return;

        const pos =
            clamp(progress, 0, 1) *
            (points.length - 1);

        const index = Math.floor(pos);

        const a = points[index];

        const b = points[
            Math.min(index + 1, points.length - 1)
        ];

        const f = pos - index;

        const x = a.x + (b.x - a.x) * f;
        const y = a.y + (b.y - a.y) * f;

        ctx.fillStyle = color;
        ctx.globalAlpha = 0.12;

        ctx.beginPath();
        ctx.arc(x, y, size * 3, 0, TAU);
        ctx.fill();

        ctx.globalAlpha = 0.95;

        ctx.beginPath();
        ctx.arc(x, y, size, 0, TAU);
        ctx.fill();
    }

    // ======================================
    // 10 SYNAPTIC CONNECTIONS
    // ======================================

    function nearestTips(a, b) {

        let best = Infinity;
        let result = null;

        for (const ba of a.branches) {

            const pa = ba.points[ba.points.length - 1];

            for (const bb of b.branches) {

                const pb = bb.points[bb.points.length - 1];

                if (!pa || !pb) continue;

                const d = distance(
                    pa.x, pa.y, pb.x, pb.y
                );

                if (d < best) {

                    best = d;
                    result = { a: pa, b: pb };
                }
            }
        }

        return result;
    }

    function updateConnections(dt) {

        const candidates = [];

        const threshold =
            Math.min(width, height) *
            CONFIG.connectionDistance;

        for (let i = 0; i < neurons.length; i++) {

            for (let j = i + 1; j < neurons.length; j++) {

                const a = neurons[i];
                const b = neurons[j];

                const d = distance(
                    a.x, a.y, b.x, b.y
                );

                if (d < threshold) {
                    candidates.push({ a, b, d });
                }
            }
        }

        candidates.sort((a, b) => a.d - b.d);

        const counts = new Map();
        const active = new Set();

        for (const pair of candidates) {

            const a = pair.a;
            const b = pair.b;

            const ca = counts.get(a.id) || 0;
            const cb = counts.get(b.id) || 0;

            if (
                ca >= CONFIG.maxConnections ||
                cb >= CONFIG.maxConnections
            ) continue;

            const key = `${a.id}:${b.id}`;

            active.add(key);

            counts.set(a.id, ca + 1);
            counts.set(b.id, cb + 1);

            if (!connections.has(key)) {

                connections.set(key, {
                    a,
                    b,
                    strength: 0,
                    phase: (a.phase + b.phase) % 1
                });
            }
        }

        for (const [key, c] of connections) {

            const target = active.has(key) ? 1 : 0;

            c.strength +=
                (target - c.strength) *
                Math.min(1, dt * CONFIG.connectionSpeed);

            if (!target && c.strength < 0.005) {
                connections.delete(key);
            }
        }
    }

    function drawConnections(t) {

        for (const c of connections.values()) {

            const tips = nearestTips(c.a, c.b);

            if (!tips) continue;

            const a = tips.a;
            const b = tips.b;

            const dx = b.x - a.x;
            const dy = b.y - a.y;

            const bend = Math.sin(
                t * 0.4 + c.phase * TAU
            ) * 0.16;

            const cx =
                (a.x + b.x) * 0.5 - dy * bend;

            const cy =
                (a.y + b.y) * 0.5 + dx * bend;

            ctx.strokeStyle = c.a.color;
            ctx.globalAlpha = c.strength * 0.35;
            ctx.lineWidth = 0.7;

            ctx.beginPath();
            ctx.moveTo(a.x, a.y);
            ctx.quadraticCurveTo(cx, cy, b.x, b.y);
            ctx.stroke();

            const u =
                (t * CONFIG.signalSpeed + c.phase) % 1;

            const v = 1 - u;

            const sx =
                v * v * a.x +
                2 * v * u * cx +
                u * u * b.x;

            const sy =
                v * v * a.y +
                2 * v * u * cy +
                u * u * b.y;

            ctx.fillStyle = c.b.color;
            ctx.globalAlpha = c.strength * 0.95;

            ctx.beginPath();
            ctx.arc(
                sx, sy, CONFIG.signalSize, 0, TAU
            );
            ctx.fill();
        }
    }

    // ======================================
    // 11 SOMA
    // ======================================

    function drawSoma(n, t) {

        const pulse =
            1 + Math.sin(t * 1.4 + n.phase) * 0.15;

        const radius =
            n.radius * pulse + n.activity * 2;

        ctx.fillStyle = n.color;
        ctx.globalAlpha = 0.07;

        ctx.beginPath();
        ctx.arc(n.x, n.y, radius * 4, 0, TAU);
        ctx.fill();

        ctx.globalAlpha = 0.75;
        ctx.beginPath();

        for (let i = 0; i <= 16; i++) {

            const a = i / 16 * TAU;

            const r = radius * (
                1 + Math.sin(a * 3 + n.phase + t) * 0.13
            );

            const x = n.x + Math.cos(a) * r;
            const y = n.y + Math.sin(a) * r;

            if (i === 0) ctx.moveTo(x, y);
            else ctx.lineTo(x, y);
        }

        ctx.closePath();
        ctx.fill();
    }

    // ======================================
    // 12 TEXT LEGIBILITY MASK
    // ======================================

    function drawMask() {

        ctx.globalAlpha = 1;

        if (width >= 700) {

            const gradient = ctx.createLinearGradient(
                width * 0.25, 0,
                width * 0.68, 0
            );

            gradient.addColorStop(0, "#000000");
            gradient.addColorStop(0.4, "rgba(0,0,0,0.9)");
            gradient.addColorStop(1, "rgba(0,0,0,0)");

            ctx.fillStyle = gradient;

            ctx.fillRect(
                0, 0, width * 0.68, height
            );

        } else {

            ctx.fillStyle = "rgba(0,0,0,0.65)";
            ctx.fillRect(0, 0, width, height);
        }
    }

    // ======================================
    // 13 RENDER PIPELINE
    // ======================================

    function render(t, dt) {

        ctx.setTransform(dpr, 0, 0, dpr, 0, 0);

        ctx.globalAlpha = 1;
        ctx.fillStyle = "#000000";
        ctx.fillRect(0, 0, width, height);

        updateNeurons(t);

        for (const n of neurons) {

            for (const branch of n.branches) {

                updateBranch(
                    branch, n.x, n.y, 0, t
                );
            }
        }

        updateConnections(dt);
        drawConnections(t);

        for (const n of neurons) {

            for (let i = 0; i < n.branches.length; i++) {

                const branch = n.branches[i];

                drawBranch(branch, n);

                if (i % 3 === 0) {

                    const progress = (
                        t * CONFIG.signalSpeed +
                        branch.phase / TAU
                    ) % 1;

                    drawSignal(
                        branch.points,
                        progress,
                        n.color,
                        CONFIG.signalSize
                    );
                }
            }

            drawSoma(n, t);
        }

        drawMask();

        ctx.globalAlpha = 1;
    }

    // ======================================
    // 14 FRAME LOOP
    // ======================================

    function frame(now) {

        raf = 0;

        if (!running) return;

        const dt = lastTime
            ? Math.min((now - lastTime) / 1000, 0.05)
            : 1 / 60;

        lastTime = now;

        if (!reducedMotion.matches) {
            time += dt;
        }

        render(time, dt);

        frameCounter++;
        fpsTimer += dt;

        if (fpsTimer >= 1) {

            fps = Math.round(frameCounter / fpsTimer);

            frameCounter = 0;
            fpsTimer = 0;
        }

        if (!reducedMotion.matches) {
            raf = requestAnimationFrame(frame);
        }
    }

    function start() {

        if (running) return;
        if (!resize()) return;

        running = true;
        lastTime = 0;

        raf = requestAnimationFrame(frame);
    }

    function stop() {

        running = false;

        if (raf) {
            cancelAnimationFrame(raf);
        }

        raf = 0;
        lastTime = 0;
        fps = 0;
        fpsTimer = 0;
        frameCounter = 0;
    }

    function isHomeVisible() {

        const page = canvas.closest(".page");

        return !document.hidden &&
            (!page || page.classList.contains("active"));
    }

    function syncVisibility() {

        if (isHomeVisible()) {
            start();
        } else {
            stop();
        }
    }

    // ======================================
    // 15 POINTER INTERACTION
    // ======================================

    const interactionArea =
        canvas.closest(".hero") ||
        canvas.parentElement;

    interactionArea.addEventListener(
        "pointermove",
        event => {

            const rect =
                canvas.getBoundingClientRect();

            pointer.x = event.clientX - rect.left;
            pointer.y = event.clientY - rect.top;
            pointer.active = true;

            if (running && reducedMotion.matches) {
                render(time, 1 / 60);
            }
        },
        { passive: true }
    );

    interactionArea.addEventListener(
        "pointerleave",
        () => {
            pointer.active = false;

            if (running && reducedMotion.matches) {
                render(time, 1 / 60);
            }
        }
    );

    // ======================================
    // 16 PAGE LIFECYCLE
    // ======================================

    window.addEventListener(
        "installationchange",
        syncVisibility
    );

    document.addEventListener(
        "visibilitychange",
        syncVisibility
    );

    const observer = new ResizeObserver(() => {

        if (!isHomeVisible()) return;

        if (resize()) {

            if (running && reducedMotion.matches) {
                render(time, 1 / 60);
            } else if (!running) {
                start();
            }
        }
    });

    observer.observe(canvas);

    reducedMotion.addEventListener("change", () => {
        stop();
        syncVisibility();
    });

    // ======================================
    // 17 DIAGNOSTICS
    // ======================================

    window.SynapticHome = {

        config: CONFIG,

        stats() {

            return {
                running,
                fps,
                neurons: neurons.length,
                connections: connections.size,
                width,
                height,
                dpr,
                reducedMotion: reducedMotion.matches
            };
        },

        rebuild() {

            generateNeurons();

            if (running) {
                render(time, 1 / 60);
            }
        },

        start,
        stop
    };

    syncVisibility();

    console.info("HOME GENERATIVE SYSTEM READY");

})();