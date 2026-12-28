// Checkpoints must be committed before a reload, including when the game is paused.
window.IceSaves = (() => {
    const prefix = 'IceDefenderIII.v1.';
    const memory = new Map();
    let permanent = true;
    try {
        localStorage.setItem(prefix+'probe', 'ok');
        localStorage.removeItem(prefix+'probe');
    } catch { permanent = false; }
    return {
        available: () => permanent,
        read(key) {
            if (memory.has(key)) return memory.get(key);
            try { return localStorage.getItem(prefix+key) || ''; }
            catch { permanent = false; return ''; }
        },
        write(key, value) {
            memory.set(key, value);
            try {
                localStorage.setItem(prefix+key, value);
                return true;
            } catch { permanent = false; return false; }
        }
    };
})();

// One audio clock for both music layers. Short sound effects use Godot's sample driver.
window.IceScore = (() => {
    let ctx, output, wind, parts = [], version = 0, volume = .68, mix = 0, air = .52;
    const log = e => console.warn('无法播放配乐', e);
    async function decode(key) {
        const format = document.createElement('audio').canPlayType('audio/ogg; codecs="vorbis"') ? '.ogg' : '.m4a';
        const response = await fetch('music/' + key + format);
        if (!response.ok) throw new Error(response.status + ' ' + key);
        return ctx.decodeAudioData(await response.arrayBuffer());
    }
    function voice(buffer, loop, time) {
        const player = ctx.createBufferSource(), level = ctx.createGain();
        player.buffer = buffer;
        player.loop = loop;
        level.gain.value = 0;
        player.connect(level).connect(output);
        player.onended = () => { player.disconnect(); level.disconnect(); };
        player.start(time);
        return {player, level};
    }
    function fade(node, target) {
        node.gain.setTargetAtTime(target, ctx.currentTime, .025);
    }
    function levels() {
        if (wind) fade(wind.level, air * .39);
        if (parts.length) fade(parts[0].level, volume * (.75 - (parts.length === 2 ? .13*mix : 0)));
        if (parts.length === 2) fade(parts[1].level, volume * .55 * mix);
    }
    function endTrack() {
        for (const {player, level} of parts) {
            fade(level, 0);
            player.stop(ctx.currentTime + .15);
        }
        parts = [];
    }
    function unlock() {
        try {
            const Audio = window.AudioContext || window.webkitAudioContext;
            try { ctx = new Audio(window.IceDevice.mobile ? { sampleRate: 32000 } : {}); }
            catch { ctx = new Audio(); }
            output = ctx.createGain();
            output.connect(ctx.destination);
            const resume = () => { if (ctx.state === 'suspended' || ctx.state === 'interrupted') ctx.resume().catch(log); };
            resume();
            document.addEventListener('pointerdown', resume);
            document.addEventListener('touchend', resume, {passive:true});
            document.addEventListener('visibilitychange', () => {
                fade(output, document.hidden ? 0 : 1);
                if (!document.hidden) resume();
            });
            decode('wind').then(buf => { wind = voice(buf, true, ctx.currentTime); levels(); }).catch(log);
        } catch (e) { log(e); }
    }
    async function play(name) {
        if (!ctx) return;
        const token = ++version;
        const names = name.startsWith('snow') ? [name, name.replace('snow', 'siege')] : [name];
        try {
            const buffers = await Promise.all(names.map(decode));
            if (token !== version) return;
            endTrack();
            const start = ctx.currentTime + .035;
            parts = buffers.map(buf => voice(buf, !['victory','loss'].includes(name), start));
            levels();
        } catch (err) {
            if (token === version) endTrack();
            log(err);
        }
    }
    return {
        unlock,
        play(name) { void play(name); },
        adjust(v, intensity, ambient) {
            if (v === volume && intensity === mix && ambient === air) return;
            volume = v; mix = intensity; air = ambient;
            levels();
        },
        stop() { ++version; endTrack(); if (wind) fade(wind.level, 0); }
    };
})();

// Fit the actual canvas to the visible safe area, including browser bars and notches.
window.IceDevice = (() => {
    const mobile = matchMedia('(pointer: coarse)').matches ||
        (navigator.maxTouchPoints > 0 && /Android|iPhone|iPad|iPod|Macintosh/i.test(navigator.userAgent));
    const screen = document.getElementById('screen');
    const canvas = document.getElementById('canvas');
    const root = document.documentElement;
    let cancel = 0;
    function fit() {
        if (!mobile) return;
        const w = screen.clientWidth, h = screen.clientHeight;
        if (!w || !h) return;
        const ratio = h > w ? 810/Math.min(1840, Math.max(1320, Math.round(810*h/w))) : 16/9;
        const width = Math.min(w,h*ratio), height = width/ratio;
        const dpr = Math.min(window.devicePixelRatio || 1, 2.25, 1660/Math.max(width,height));
        canvas.style.width = width + 'px';
        canvas.style.height = height + 'px';
        const rw = Math.round(width*dpr), rh = Math.round(height*dpr);
        if (canvas.width !== rw || canvas.height !== rh) {
            ++cancel;
            canvas.width = rw; canvas.height = rh;
        }
    }
    if (mobile) {
        document.body.classList.add('touch');
        window.addEventListener('resize', fit);
        window.visualViewport?.addEventListener('resize', fit);
        if (window.ResizeObserver) new ResizeObserver(fit).observe(screen);
        canvas.addEventListener('touchcancel', () => ++cancel, {capture:true});
        window.addEventListener('blur', () => ++cancel);
        document.addEventListener('visibilitychange', () => ++cancel);
        document.addEventListener('gesturestart', e => e.preventDefault(), {passive:false});
    }
    return {mobile, fit, get epoch(){return cancel;}, get hidden(){return document.hidden;},
        full: !!(root.requestFullscreen || root.webkitRequestFullscreen),
        toggle() {
            const active = document.fullscreenElement || document.webkitFullscreenElement;
            try {
                let promise = active ? (document.exitFullscreen || document.webkitExitFullscreen).call(document)
                    : (root.requestFullscreen || root.webkitRequestFullscreen).call(root);
                if (promise) promise.catch(()=>{});
            } catch {}
        }
    };
})();
