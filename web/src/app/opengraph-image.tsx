import { ImageResponse } from 'next/og';

export const size = {
  width: 1200,
  height: 630,
};

export const contentType = 'image/png';

export default function OpenGraphImage() {
  return new ImageResponse(
    (
      <div
        style={{
          width: '100%',
          height: '100%',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          backgroundColor: '#f2f2f7',
          backgroundImage:
            'radial-gradient(circle at 12% 10%, rgba(232,137,102,0.38), transparent 45%), radial-gradient(circle at 88% 20%, rgba(128,178,232,0.32), transparent 48%)',
          padding: 56,
          fontFamily: 'system-ui, sans-serif',
        }}
      >
        <div
          style={{
            width: '100%',
            height: '100%',
            display: 'flex',
            flexDirection: 'column',
            justifyContent: 'space-between',
            borderRadius: 40,
            background: 'rgba(255,255,255,0.88)',
            border: '2px solid rgba(255,255,255,0.96)',
            boxShadow: '0 24px 60px rgba(18,18,20,0.10)',
            padding: 64,
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: 18 }}>
            <div
              style={{
                width: 68,
                height: 68,
                borderRadius: 20,
                background: 'linear-gradient(135deg, #d8724e, #a64627)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: '#fff',
                fontSize: 36,
                fontWeight: 800,
              }}
            >
              M
            </div>
            <div style={{ fontSize: 34, fontWeight: 700, color: '#121214' }}>
              MobiMind AI
            </div>
          </div>

          <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
            <div
              style={{
                display: 'flex',
                flexDirection: 'column',
                fontSize: 64,
                fontWeight: 700,
                lineHeight: 1.08,
                color: '#121214',
              }}
            >
              <span>Download your AI once.</span>
              <span>Chat anywhere.</span>
            </div>
            <div style={{ fontSize: 28, color: '#4a4a52' }}>
              Offline-first Android AI chat powered by llama.cpp · 39 verified GGUF models
            </div>
          </div>

          <div style={{ display: 'flex', gap: 16 }}>
            {['On-Device Inference', 'SHA-256 Verified', 'No Ads · No Trackers'].map((label) => (
              <div
                key={label}
                style={{
                  borderRadius: 999,
                  background: 'rgba(198,93,59,0.12)',
                  color: '#a64627',
                  padding: '10px 22px',
                  fontSize: 22,
                  fontWeight: 700,
                }}
              >
                {label}
              </div>
            ))}
          </div>
        </div>
      </div>
    ),
    { ...size }
  );
}
