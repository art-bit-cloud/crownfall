"""The sounds of the arrival at the castle: the chains that drag, and the chains that are pulled tight.
Usage: blender -b --factory-startup -P art/arrival_sounds.py
Nothing is recorded: each link is a small bell of iron, and there are hundreds of them."""
import os
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "opening")
rng = np.random.default_rng(7)


def link(size: float) -> np.ndarray:
    """One link that hits another. Bigger is lower and rings longer."""
    length = int(RATE * (0.05 + 0.13 * size))
    t = np.arange(length) / RATE
    base = rng.uniform(1500, 2700) / (0.65 + size * 0.75)
    out = np.zeros(length)
    for ratio, loud, fade in ((1.0, 1.0, 26), (1.58, 0.75, 34), (2.41, 0.6, 46), (3.17, 0.42, 62), (4.36, 0.28, 85)):
        out += loud * np.sin(2 * np.pi * base * ratio * rng.uniform(0.985, 1.015) * t + rng.uniform(0, 6.28)) * np.exp(-t * fade / (0.5 + size))
    out += rng.normal(0, 0.8, length) * np.exp(-t * 420)
    return out * np.minimum(t * 3000, 1.0)


def band(sound: np.ndarray, low: float, high: float) -> np.ndarray:
    spectrum = np.fft.rfft(sound)
    hertz = np.fft.rfftfreq(len(sound), 1 / RATE)
    spectrum *= 1 / (1 + (low / np.maximum(hertz, 1)) ** 4) / (1 + (hertz / high) ** 4)
    return np.fft.irfft(spectrum, len(sound))


def put(track: np.ndarray, sound: np.ndarray, second: float, loud: float) -> None:
    at = int(second * RATE)
    end = min(at + len(sound), len(track))
    if at < end:
        track[at:end] += sound[:end - at] * loud


def room(sound: np.ndarray, share: float, seconds: float) -> np.ndarray:
    """The passage of the gate answers."""
    t = np.arange(int(RATE * seconds)) / RATE
    tail = band(rng.normal(0, 1, len(t)) * np.exp(-t * 5.5 / seconds), 250, 4200)
    tail /= np.sqrt(np.sum(tail ** 2))
    size = len(sound) + len(tail)
    wet = np.fft.irfft(np.fft.rfft(sound, size) * np.fft.rfft(tail, size), size)
    return np.concatenate([sound, np.zeros(len(tail))]) + wet * share


def save(name: str, sound: np.ndarray, peak: float) -> None:
    sound = np.tanh(sound / np.max(np.abs(sound)) * 1.5)
    sound = sound / np.max(np.abs(sound)) * peak
    fade = int(RATE * 0.03)
    sound[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((sound * 32767).astype("<i2").tobytes())
    print("SOUND %s %.2f s" % (name, len(sound) / RATE))


def drag(seconds: float, step: float, stops: float) -> np.ndarray:
    """At each step the chain jumps ahead, and between them it scrapes the stone."""
    track = np.zeros(int(RATE * seconds))
    t = np.arange(len(track)) / RATE
    going = np.clip((stops - t) / 0.9, 0, 1) * np.clip(t / 0.5, 0, 1)
    jump = np.exp(-((t % step) / step) * 3.2)
    second = 0.05
    while second < stops + 0.25:
        i = min(int(second * RATE), len(track) - 1)
        put(track, link(rng.uniform(0.2, 0.9)), second, (0.12 + 0.75 * jump[i]) * max(going[i], 0.08) * rng.uniform(0.25, 1.0))
        second += rng.exponential(0.011 + 0.030 * (1 - jump[i]))
    scrape = band(rng.normal(0, 1, len(track)), 700, 3400)
    track += scrape / np.max(np.abs(scrape)) * going * (0.18 + 0.55 * jump)
    return track


def pull() -> np.ndarray:
    """It runs through the hands and stops tight."""
    track = np.zeros(int(RATE * 1.5))
    second = 0.0
    while second < 0.42:
        put(track, link(rng.uniform(0.3, 1.0)), second, 0.25 + second * 1.1)
        second += rng.uniform(0.008, 0.028)
    for i in range(9):
        put(track, link(rng.uniform(1.1, 1.8)), 0.42 + rng.uniform(0, 0.018), 1.0)
    for i in range(26):
        put(track, link(rng.uniform(0.3, 0.9)), 0.5 + rng.exponential(0.2), 0.22)
    return track


save("chain_drag", room(drag(7.2, 0.62, 6.5), 0.55, 1.1), 0.72)
save("chain_pull", room(pull(), 0.6, 1.3), 0.9)
