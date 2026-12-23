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
          flexDirection: 'column',
          justifyContent: 'space-between',
          backgroundColor: '#faf9f5',
          padding: 72,
          fontFamily: 'system-ui, sans-serif',
        }}
      >
        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            borderBottom: '1px solid #dedcd1',
            paddingBottom: 28,
          }}
        >
          <div
            style={{
              fontSize: 24,
              fontWeight: 700,
              letterSpacing: '0.18em',
              color: '#141413',
              textTransform: 'uppercase',
            }}
          >
            MOBIMIND AI
          </div>
          <div
            style={{
              fontSize: 18,
              letterSpacing: '0.08em',
              color: '#5e5d59',
              textTransform: 'uppercase',
            }}
          >
            ANDROID · V1.0.0 · OFFLINE-FIRST
          </div>
        </div>

        <div style={{ display: 'flex', flexDirection: 'column', gap: 22 }}>
          <div
            style={{
              display: 'flex',
              flexDirection: 'column',
              fontSize: 74,
              fontWeight: 600,
              lineHeight: 1.04,
              letterSpacing: '-0.02em',
              color: '#141413',
            }}
          >
            <span>Download your AI once.</span>
            <span>Chat anywhere.</span>
          </div>
          <div style={{ fontSize: 26, color: '#5e5d59', lineHeight: 1.4 }}>
            39 SHA-256 verified open-weight GGUF models running locally on Android with llama.cpp.
          </div>
        </div>

        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 14,
            borderTop: '1px solid #dedcd1',
            paddingTop: 28,
          }}
        >
          {['ON-DEVICE INFERENCE', 'ARM KLEIDIAI V1.32.0', 'NO ADS · NO TRACKERS'].map(
            (label) => (
              <div
                key={label}
                style={{
                  borderRadius: 4,
                  backgroundColor: '#f5f4ed',
                  border: '1px solid #dedcd1',
                  color: '#30302e',
                  padding: '8px 14px',
                  fontSize: 16,
                  fontWeight: 600,
                  letterSpacing: '0.06em',
                }}
              >
                {label}
              </div>
            )
          )}
        </div>
      </div>
    ),
    { ...size }
  );
}
