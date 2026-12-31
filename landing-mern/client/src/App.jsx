import { useEffect, useState } from 'react';

const DEFAULT_INFO = {
  name: 'Invoice Maker',
  version: '1.0',
  platform: 'Android 8.0+',
  fileName: 'invoice-maker.apk',
  downloadUrl:
    'https://github.com/Baakaa333/invoice-maker/releases/latest/download/invoice-maker.apk',
  repoUrl: 'https://github.com/Baakaa333/invoice-maker',
  downloads: 0,
};

const FEATURES = [
  {
    title: 'Invoices & 3 PDF templates',
    desc: 'Modern A4, Classic Ledger, and 80mm thermal PDFs with 13% VAT/PAN, QR payment, signature, and line-item image URLs.',
    icon: <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z M14 2v6h6" />,
  },
  {
    title: 'Party Khata ledger',
    desc: 'Customers and suppliers with clear Paid and Due totals, running balances, and one-tap WhatsApp/SMS reminders.',
    icon: (
      <>
        <path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2" />
        <circle cx="9" cy="7" r="4" />
      </>
    ),
  },
  {
    title: 'Device reminders',
    desc: 'Offline device notifications for due invoices, party follow-ups, orders, payments, expenses, and low stock.',
    icon: (
      <>
        <path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9" />
        <path d="M13.73 21a2 2 0 0 1-3.46 0" />
      </>
    ),
  },
  {
    title: 'Inventory & stock alerts',
    desc: 'Track SKUs, buy/sell pricing, and low-stock items. Quantities deduct automatically when an invoice is issued.',
    icon: <path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z" />,
  },
  {
    title: 'Reports & exports',
    desc: 'Sales, Purchases, Day Book, Party Statement, Profit & Loss, and Stock Summary exported to PDF or CSV.',
    icon: (
      <>
        <line x1="18" y1="20" x2="18" y2="10" />
        <line x1="12" y1="20" x2="12" y2="4" />
        <line x1="6" y1="20" x2="6" y2="14" />
      </>
    ),
  },
  {
    title: '100% offline & local backup',
    desc: 'Stored privately on your phone with SQLite. Edit any invoice anytime and export a backup copy whenever needed.',
    icon: (
      <>
        <rect x="3" y="11" width="18" height="11" rx="2" ry="2" />
        <path d="M7 11V7a5 5 0 0 1 10 0v4" />
      </>
    ),
  },
];

function Sparkline({ color = '#10b981', d }) {
  return (
    <svg width="78" height="36" viewBox="0 0 78 36" fill="none" aria-hidden="true">
      <path
        className="spark-path"
        d={d}
        stroke={color}
        strokeWidth="2.4"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

function DownloadIcon() {
  return (
    <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4" />
      <polyline points="7 10 12 15 17 10" />
      <line x1="12" y1="15" x2="12" y2="3" />
    </svg>
  );
}

export default function App() {
  const [info, setInfo] = useState(DEFAULT_INFO);

  useEffect(() => {
    fetch('/api/info')
      .then((res) => (res.ok ? res.json() : null))
      .then((data) => {
        if (data) setInfo((prev) => ({ ...prev, ...data }));
      })
      .catch(() => {});
  }, []);

  async function handleDownload(e) {
    e.preventDefault();
    try {
      const res = await fetch('/api/downloads', { method: 'POST' });
      if (res.ok) {
        const data = await res.json();
        setInfo((prev) => ({ ...prev, downloads: data.downloads }));
      }
    } catch {
      // Allow direct APK download even if tracking is unavailable.
    }
    window.location.href = info.downloadUrl;
  }

  return (
    <>
      <header className="header">
        <div className="container nav">
          <a href="#top" className="brand">
            <span className="brand-mark" aria-hidden="true">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round">
                <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                <polyline points="14 2 14 8 20 8" />
              </svg>
            </span>
            <span>{info.name}</span>
          </a>
          <nav className="nav-links" aria-label="Primary">
            <a href="#features">Features</a>
            <a href="#download">Download</a>
            <a href="#faq">FAQ</a>
          </nav>
          <a href={info.downloadUrl} className="btn btn-primary btn-sm" onClick={handleDownload}>
            <DownloadIcon />
            Download APK
          </a>
        </div>
      </header>

      <main id="top">
        <section className="hero">
          <div className="container">
            <h1 className="anim-up">
              Manage your billing and Khata
              <br />
              with effortless offline speed.
            </h1>
            <p className="hero-sub anim-up delay-1">
              Create clean invoices, track paid and due balances, manage stock, and get device
              reminders—built for Android with zero internet required.
            </p>
            <div className="hero-cta anim-up delay-2">
              <a href={info.downloadUrl} className="btn btn-primary" onClick={handleDownload}>
                <DownloadIcon />
                Download APK &mdash; it&apos;s free
              </a>
              <a href="#features" className="btn btn-outline">
                Explore features
              </a>
            </div>

            {/* Animated Dashboard + Realistic Smartphone Collage */}
            <div className="showcase anim-up delay-3" aria-label="Invoice Maker preview">
              <div className="side-col">
                <div className="dash-card float-a">
                  <div className="card-head">
                    <span>Total Sales</span>
                    <span>&bull;&bull;&bull;</span>
                  </div>
                  <div className="card-row-split">
                    <div className="big-num tabular">Rs. 1,42,800</div>
                    <Sparkline color="#10b981" d="M2 30 L14 22 L24 27 L38 14 L50 20 L62 8 L76 12" />
                  </div>
                  <div className="card-foot">
                    <span>Avg. sales Rs. 48,200</span>
                    <span className="growth-pill">&#9650; 12.4%</span>
                  </div>
                </div>

                <div className="dash-card float-b">
                  <div className="card-head">
                    <span>Party Khata Stats</span>
                    <span>&bull;&bull;&bull;</span>
                  </div>
                  <div className="stats-pair tabular">
                    <div>
                      <div className="mini-stat-val">Rs. 48.5k</div>
                      <div className="mini-stat-lbl">To receive</div>
                    </div>
                    <div>
                      <div className="mini-stat-val">
                        Rs. 12.2k
                        <span className="growth-pill">&#9650; 4.5%</span>
                      </div>
                      <div className="mini-stat-lbl">To pay</div>
                    </div>
                  </div>
                  <div className="gauge-wrap" aria-hidden="true">
                    <svg width="190" height="104" viewBox="0 0 190 104" fill="none">
                      <path
                        d="M 15 94 A 80 80 0 0 1 175 94"
                        stroke="#e6ecf5"
                        strokeWidth="22"
                        strokeLinecap="round"
                      />
                      <path
                        className="gauge-progress"
                        d="M 15 94 A 80 80 0 0 1 175 94"
                        stroke="#2451df"
                        strokeWidth="22"
                        strokeLinecap="round"
                      />
                    </svg>
                  </div>
                </div>
              </div>

              <div className="phone anim-up delay-4">
                <div className="phone-screen">
                  <div className="phone-status">
                    <span>9:41</span>
                    <div className="dynamic-island" aria-hidden="true">
                      <span className="island-lens" />
                    </div>
                    <span className="status-icons" aria-hidden="true">
                      <svg width="13" height="10" viewBox="0 0 13 10" fill="currentColor">
                        <rect x="0" y="6" width="2" height="4" rx="0.5" />
                        <rect x="3.5" y="4" width="2" height="6" rx="0.5" />
                        <rect x="7" y="2" width="2" height="8" rx="0.5" />
                        <rect x="10.5" y="0" width="2" height="10" rx="0.5" />
                      </svg>
                      <svg width="19" height="10" viewBox="0 0 22 11" fill="none">
                        <rect x="0.75" y="0.75" width="17.5" height="9.5" rx="2.2" stroke="currentColor" strokeWidth="1.2" opacity="0.45" />
                        <rect x="2.2" y="2.2" width="13" height="6.6" rx="1.2" fill="currentColor" />
                        <path d="M20 3.6V7.4C20.8 7 21.2 6.3 21.2 5.5C21.2 4.7 20.8 4 20 3.6Z" fill="currentColor" opacity="0.45" />
                      </svg>
                    </span>
                  </div>
                  <div className="phone-appbar">
                    <span className="phone-appbar-brand">
                      <span className="phone-appbar-dot">IM</span>
                      Invoice Maker
                    </span>
                    <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#475569" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                      <path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9" />
                      <path d="M13.73 21a2 2 0 0 1-3.46 0" />
                    </svg>
                  </div>
                  <div className="phone-body">
                    <div className="phone-welcome">
                      <strong>Welcome back</strong>
                      <span>Ready to manage your offline Khata</span>
                    </div>
                    <div className="phone-tabs">
                      <span className="phone-tab active">All</span>
                      <span className="phone-tab">Paid</span>
                      <span className="phone-tab">Due</span>
                      <span className="phone-tab">Stock</span>
                    </div>
                    <div className="phone-kpi">
                      <div>
                        <div className="phone-kpi-lbl">Cash &amp; Bank</div>
                        <div className="phone-kpi-val tabular">Rs. 94,300</div>
                      </div>
                      <Sparkline color="#2451df" d="M2 28 L16 20 L30 24 L46 12 L60 16 L76 6" />
                    </div>
                    <div className="phone-kpi">
                      <div>
                        <div className="phone-kpi-lbl">Total Sales</div>
                        <div className="phone-kpi-val tabular">Rs. 1,42,800</div>
                      </div>
                      <Sparkline color="#10b981" d="M2 30 L18 18 L32 24 L48 14 L62 19 L76 7" />
                    </div>
                    <div className="phone-mini-row">
                      <div>
                        <strong>Himalaya Print</strong>
                        <span>INV-0018 &middot; Due tomorrow</span>
                      </div>
                      <span className="tag-due tabular">Due 5k</span>
                    </div>
                    <div className="phone-mini-row">
                      <div>
                        <strong>Everest Paper</strong>
                        <span>INV-0017 &middot; Settled</span>
                      </div>
                      <span className="tag-paid">Paid</span>
                    </div>
                  </div>
                  <div className="phone-bottom-nav" aria-hidden="true">
                    <span className="active">Home</span>
                    <span>Parties</span>
                    <span>Bills</span>
                    <span>Stock</span>
                    <span>Reports</span>
                  </div>
                  <div className="phone-home-bar" aria-hidden="true" />
                </div>
              </div>

              <div className="side-col">
                <div className="dash-card dash-card-blue float-b">
                  <div className="card-head">
                    <span>Net Cash &amp; Profit</span>
                    <span>&bull;&bull;&bull;</span>
                  </div>
                  <div className="big-num tabular">Rs. 94,300.00</div>
                  <div className="card-foot">
                    <span>Avg. Profit Rs. 48,200</span>
                    <span>See more &#8599;</span>
                  </div>
                </div>

                <div className="dash-card float-a">
                  <div className="card-head">
                    <span>Invoices &amp; Stock</span>
                    <span style={{ fontSize: 11.5, color: '#64748b' }}>Live offline</span>
                  </div>
                  <table className="mini-table tabular">
                    <thead>
                      <tr>
                        <th>Invoice / Item</th>
                        <th>Party</th>
                        <th>Status</th>
                      </tr>
                    </thead>
                    <tbody>
                      <tr>
                        <td>INV-0018</td>
                        <td>Himalaya Print</td>
                        <td><span className="tag-due">Due</span></td>
                      </tr>
                      <tr>
                        <td>INV-0017</td>
                        <td>Everest Paper</td>
                        <td><span className="tag-paid">Paid</span></td>
                      </tr>
                      <tr>
                        <td>A4 Paper Box</td>
                        <td>18 pcs left</td>
                        <td><span className="tag-paid">In stock</span></td>
                      </tr>
                      <tr>
                        <td>INV-0016</td>
                        <td>KTM Pack</td>
                        <td><span className="tag-paid">Paid</span></td>
                      </tr>
                    </tbody>
                  </table>
                </div>
              </div>
            </div>
          </div>
        </section>

        <section id="features" className="section">
          <div className="container">
            <h2 className="section-title">Everything you need, completely offline.</h2>
            <p className="section-lead">
              Built for small businesses, print studios, and shops that want fast, reliable billing with zero cloud lock-in.
            </p>
            <div className="features-grid">
              {FEATURES.map((item) => (
                <article className="feature-card" key={item.title}>
                  <div className="feature-icon">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                      {item.icon}
                    </svg>
                  </div>
                  <h3>{item.title}</h3>
                  <p>{item.desc}</p>
                </article>
              ))}
            </div>
          </div>
        </section>

        <section id="download" className="section section-subtle">
          <div className="container">
            <div className="download-card">
              <div>
                <h2 className="section-title">Download {info.name}</h2>
                <p className="section-lead" style={{ marginBottom: 24 }}>
                  Install the latest Android APK directly on your device and start billing offline in under a minute.
                </p>
                <div className="hero-cta" style={{ marginBottom: 0, justifyContent: 'flex-start' }}>
                  <a href={info.downloadUrl} className="btn btn-primary" onClick={handleDownload}>
                    <DownloadIcon />
                    Download APK (v{info.version})
                  </a>
                  <a href={info.repoUrl} className="btn btn-outline" target="_blank" rel="noopener noreferrer">
                    View on GitHub
                  </a>
                </div>
                <div className="dl-meta tabular">
                  {info.platform} &middot; <code>{info.fileName}</code> &middot; {info.downloads} downloads tracked
                </div>
              </div>

              <ol className="steps">
                <li className="step">
                  <span className="step-num">1</span>
                  <div>
                    <strong>Download the APK</strong>
                    <span>Tap Download APK and wait for the file to finish saving.</span>
                  </div>
                </li>
                <li className="step">
                  <span className="step-num">2</span>
                  <div>
                    <strong>Allow installation</strong>
                    <span>Open the file and allow unknown apps if Android prompts.</span>
                  </div>
                </li>
                <li className="step">
                  <span className="step-num">3</span>
                  <div>
                    <strong>Enable reminders &amp; begin</strong>
                    <span>Open {info.name}, allow notifications, and add your business profile.</span>
                  </div>
                </li>
              </ol>
            </div>
          </div>
        </section>

        <section id="faq" className="section">
          <div className="container">
            <h2 className="section-title" style={{ marginBottom: 24 }}>Common questions</h2>
            <div className="faq">
              <details open>
                <summary>Does it work completely offline?</summary>
                <p>Yes. Invoices, parties, Khata balances, inventory, reports, PDF exports, and device reminders run locally using SQLite.</p>
              </details>
              <details>
                <summary>Can I edit an invoice after saving it?</summary>
                <p>Yes. Edit any invoice or estimate from the Invoices list or detail screen, and your party Paid/Due balances update automatically.</p>
              </details>
              <details>
                <summary>How do I back up my data?</summary>
                <p>Export your local database backup file from Settings, or export reports to PDF and Excel/CSV anytime.</p>
              </details>
            </div>
          </div>
        </section>
      </main>

      <footer className="footer">
        <div className="container footer-inner">
          <span>&copy; 2026 {info.name}</span>
          <div className="footer-links">
            <a href="#features">Features</a>
            <a href="#download">Download</a>
            <a href={info.repoUrl} target="_blank" rel="noopener noreferrer">GitHub</a>
          </div>
        </div>
      </footer>
    </>
  );
}
