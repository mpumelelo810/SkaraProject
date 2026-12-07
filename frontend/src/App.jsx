import { useEffect, useState } from 'react'
import { supabase } from './supabase'
import './App.css'
import Account from './Account'

const money = value => new Intl.NumberFormat('en-SZ', { style: 'currency', currency: 'SZL' }).format(Number(value) || 0)
const seed = [
  { id: 1, label: 'Monthly contribution', date: '12 Sep 2026', amount: 150 },
  { id: 2, label: 'Health savings top-up', date: '04 Sep 2026', amount: 80 },
  { id: 3, label: 'Starting balance', date: '01 Sep 2026', amount: 250 },
]

function Brand() {
  return <span className="brand"><span className="brand-mark">✦</span><span>Sikhwama<small>HEALTH INSURANCE</small></span></span>
}
function Notice() {
  return <div className="notice"><span className="notice-dot" /> Concept demo: balances and contributions are simulated. No real money or insurance cover.</div>
}
function Header({ page, go }) {
  const [open, setOpen] = useState(false)
  const nav = target => { go(target); setOpen(false) }
  return <header className="header"><div className="wrap header-inner">
    <button className="brand-button" onClick={() => nav('home')} aria-label="Sikhwama home"><Brand /></button>
    <button className="menu" onClick={() => setOpen(!open)} aria-label={open ? 'Close menu' : 'Open menu'} aria-expanded={open}>{open ? '✕' : '☰'}</button>
    <nav className={open ? 'nav open' : 'nav'} aria-label="Main navigation">
      <button className={page === 'home' ? 'active' : ''} onClick={() => nav('home')}>Home</button>
      <button className={page === 'how' ? 'active' : ''} onClick={() => nav('how')}>How it works</button>
      <button className={page === 'about' ? 'active' : ''} onClick={() => nav('about')}>About the project</button>
      <button className="nav-cta" onClick={() => nav('demo')}>Explore demo <span>↗</span></button>
      <button className={page === 'account' ? 'active' : ''} onClick={() => nav('account')}>My account</button>
    </nav>
  </div></header>
}
function Home({ go }) {
  return <>
    <section className="hero"><div className="wrap hero-grid"><div className="hero-copy">
      <span className="eyebrow">A HEALTHIER WAY TO PREPARE</span>
      <h1>Small steps today.<br /><em>More peace of mind</em><br />tomorrow.</h1>
      <p>Healthcare costs do not always arrive when you expect them. Sikhwama explores a simple way to build a dedicated health balance, one contribution at a time.</p>
      <div className="actions"><button className="button primary" onClick={() => go('demo')}>Explore the demo <span>→</span></button><button className="text-button" onClick={() => go('how')}>See how it works ↗</button></div>
      <div className="hero-foot"><span>✳</span> Designed around everyday life in Eswatini</div>
    </div><div className="hero-art" aria-label="Illustration of a growing health balance"><div className="orbit one" /><div className="orbit two" /><div className="sun">✦</div>
      <div className="sample-card"><div className="sample-top"><span>✦</span> YOUR HEALTH BALANCE <b>•••</b></div><strong>E 480<span>.00</span></strong><small>Building a little at a time</small><div className="card-flower">✳</div></div>
      <div className="float-card"><span>♡</span><div><strong>+ E 30.00</strong><small>A little more set aside</small></div></div><small className="art-caption">Illustration, not a live account</small>
    </div></div></section>
    <section className="section"><div className="wrap"><div className="section-heading"><span className="eyebrow">THE IDEA</span><h2>Care starts before<br />you need it.</h2><p>A dedicated place to prepare for healthcare expenses, with a clear view of every contribution.</p></div>
      <div className="features">
        <article><span className="feature-icon">◇</span><small>01</small><h3>Save in small amounts</h3><p>The original concept proposes setting aside at least 6% from eligible transactions. The method still needs a payment partner.</p></article>
        <article><span className="feature-icon">↗</span><small>02</small><h3>See your progress</h3><p>Follow a savings goal, balance and complete transaction history in one clear view.</p></article>
        <article><span className="feature-icon">♡</span><small>03</small><h3>Plan for care</h3><p>The long-term vision is to request payments to approved healthcare providers from available savings.</p></article>
      </div>
    </div></section>
    <section className="story-band"><div className="wrap story-grid"><div><span className="eyebrow">BUILT FOR REAL LIFE</span><h2>What if preparing for healthcare felt possible every day?</h2></div><div><p>Sikhwama began as a University of Eswatini project. We are rebuilding the prototype around trustworthy accounts and transparent savings before connecting real payments.</p><button className="button light" onClick={() => go('about')}>Read our story <span>→</span></button></div></div></section>
    <section className="closing"><div className="wrap closing-inner"><div><span className="eyebrow">TRY THE CONCEPT</span><h2>See how small contributions add up.</h2><p>Explore a simulated dashboard. No sign-up or payment details needed.</p></div><button className="button primary" onClick={() => go('demo')}>Open demo dashboard <span>→</span></button></div></section>
  </>
}
function How() {
  const [amount, setAmount] = useState('100')
  const [frequency, setFrequency] = useState('20')
  const [rate, setRate] = useState(6)
  const monthly = Math.max(0, Number(amount) || 0) * Math.max(0, Number(frequency) || 0) * rate / 100
  return <main className="wrap page"><span className="eyebrow">THE SIKHWAMA CONCEPT</span><h1>Make room for health<br /><em>in your everyday plans.</em></h1><p className="lead">The original idea: set aside a portion of eligible transactions in a dedicated health account. These calculations illustrate the concept; they do not move money.</p>
    <div className="steps">{[
      ['01','Choose a goal','Decide what you want to prepare for and how much to put aside.'],
      ['02','Contribute gradually','The academic proposal suggested a minimum of 6% from eligible transactions.'],
      ['03','Track every step','See contributions and the balance in a transparent history.'],
      ['04','Use funds for care','A future flow could support payment requests to approved providers.'],
    ].map(([n,title,copy]) => <article key={n}><span>{n}</span><h3>{title}</h3><p>{copy}</p></article>)}</div>
    <div className="calculator"><div><span className="eyebrow">EXPLORE THE NUMBERS</span><h2>What could small amounts become?</h2><p>Change the values to see possible contributions over time. This is a planning example, not an insurance quote or a promise of returns.</p></div><div className="calc-form">
      <label>Typical transaction amount (E)<input type="number" min="0" value={amount} onChange={e=>setAmount(e.target.value)} /></label>
      <label>Transactions per month<input type="number" min="0" value={frequency} onChange={e=>setFrequency(e.target.value)} /></label>
      <label>Contribution rate <strong>{rate}%</strong><input type="range" min="6" max="25" value={rate} onChange={e=>setRate(Number(e.target.value))} /></label>
      <div className="calc-results"><div><small>Per transaction</small><strong>{money((Number(amount)||0)*rate/100)}</strong></div><div><small>After 12 months</small><strong>{money(monthly*12)}</strong></div></div>
    </div></div>
  </main>
}
function About() {
  return <main className="wrap page"><span className="eyebrow">ABOUT THE PROJECT</span><h1>A student idea with<br /><em>a practical purpose.</em></h1><p className="lead">Sikhwama started as a CSC499 project at the University of Eswatini by Mpumelelo Mancoba Dlamini and Mfanwekhaya Jeffrey Dube. It explored health savings and an academic prediction experiment using synthetic data.</p>
    <div className="about-grid"><div className="quote"><span>“</span><p>Prepare a little at a time, and know where you stand.</p><small>The idea behind Sikhwama</small></div><div><h2>Where the project stands</h2><p>The Django repository is an early prototype with public pages, account forms and data models. It does not process payments, provide insurance cover or pay clinics. The regression experiment is not connected to the running application.</p><p>The next step is to repair the foundation, build secure accounts and create a traceable contribution history with simulated money. Real financial integration requires suitable partners and further testing.</p><a href="https://github.com/mpumelelo810/SkaraProject" target="_blank" rel="noreferrer">View the GitHub repository ↗</a></div></div><Notice />
  </main>
}

function Demo() {
  const [rows, setRows] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [refresh, setRefresh] = useState(0)

  useEffect(() => {
    let active = true
    async function loadDataset() {
      setLoading(true)
      setError('')
      try {
        const columns = 'transaction_id,synthetic_user_id,created_at,amount_cents,channel,status,is_planted_anomaly,anomaly_type,scenario_note'
        const pages = await Promise.all(
          Array.from({ length: 5 }, (_, page) =>
            supabase
              .from('synthetic_demo_transactions')
              .select(columns)
              .order('created_at', { ascending: false })
              .order('transaction_id', { ascending: false })
              .range(page * 1000, (page + 1) * 1000 - 1)
          )
        )
        const failed = pages.find(page => page.error)
        if (failed) throw failed.error
        const data = pages.flatMap(page => page.data || [])
        if (active) setRows(data)
      } catch (loadError) {
        if (active) setError(loadError.message || 'Unable to load the synthetic dataset.')
      } finally {
        if (active) setLoading(false)
      }
    }
    loadDataset()
    return () => { active = false }
  }, [refresh])

  const totalAmount = rows.reduce((sum, row) => sum + row.amount_cents, 0) / 100
  const anomalyRows = rows.filter(row => row.is_planted_anomaly)
  const memberCount = new Set(rows.map(row => row.synthetic_user_id)).size
  const anomalyTypes = ['HIGH_VALUE', 'VELOCITY_BURST', 'REPEATED_AMOUNT', 'UNUSUAL_HOUR', 'BEHAVIOUR_SHIFT']
  const latest = rows.slice(0, 12)
  const dateLabel = value => new Intl.DateTimeFormat('en-SZ', {
    dateStyle: 'medium',
    timeStyle: 'short',
    timeZone: 'Africa/Mbabane',
  }).format(new Date(value))

  return <main className="wrap page dashboard">
    <span className="eyebrow">SYNTHETIC PORTFOLIO DATASET</span>
    <div className="dash-heading">
      <div>
        <h1>Explore the Sikhwama<br /><em>demo dataset.</em></h1>
        <p className="lead">A read-only view of simulated contribution activity in Emalangeni (SZL). Every record is synthetic; no real money or member activity is represented.</p>
      </div>
      <button className="reset" onClick={() => setRefresh(value => value + 1)} disabled={loading}>Reload dataset</button>
    </div>
    <Notice />
    {loading && <p role="status">Loading the 5,000 synthetic transactions…</p>}
    {error && <p className="status" role="alert">Dataset could not be loaded: {error}</p>}
    {!loading && !error && <>
      <div className="dash-grid" style={{ marginTop: 20 }}>
        <section className="balance-box">
          <div>TOTAL SIMULATED CONTRIBUTIONS <span>✦</span></div>
          <strong>{money(totalAmount)}</strong>
          <p>Aggregate amount across {memberCount.toLocaleString()} synthetic members. This is not a real fund balance.</p>
          <span className="watermark">✳</span>
        </section>
        <section className="panel">
          <h2>Dataset overview</h2>
          <div className="calc-results dataset-stats">
            <div><small>Transactions</small><strong>{rows.length.toLocaleString()}</strong></div>
            <div><small>Synthetic members</small><strong>{memberCount.toLocaleString()}</strong></div>
            <div><small>Planted anomalies</small><strong>{anomalyRows.length.toLocaleString()}</strong></div>
          </div>
          <p className="dataset-note">Anomaly labels are planted simulation ground truth for testing and learning, not proof of fraud.</p>
        </section>
      </div>
      <div className="dash-grid lower">
        <section className="panel">
          <div className="panel-head"><h2>Latest transactions</h2><small>12 of {rows.length.toLocaleString()}</small></div>
          {latest.map(row => <div className="entry" key={row.transaction_id}>
            <span className={row.is_planted_anomaly ? 'entry-icon anomaly-flag' : 'entry-icon'}>{row.is_planted_anomaly ? '!' : '+'}</span>
            <span>
              <strong>{row.transaction_id} · {row.synthetic_user_id}</strong>
              <small>{dateLabel(row.created_at)} · {row.channel.replaceAll('_', ' ')} · {row.status}</small>
              {row.is_planted_anomaly && <small className="anomaly-label">PLANTED: {row.anomaly_type.replaceAll('_', ' ')} — {row.scenario_note}</small>}
            </span>
            <b>{money(row.amount_cents / 100)}</b>
          </div>)}
        </section>
        <section className="panel">
          <div className="panel-head"><h2>Planted anomaly types</h2><small>{anomalyRows.length} total</small></div>
          {anomalyTypes.map(type => <div className="entry" key={type}>
            <span className="entry-icon anomaly-flag">!</span>
            <span><strong>{type.replaceAll('_', ' ')}</strong><small>Simulated investigation scenario</small></span>
            <b>{anomalyRows.filter(row => row.anomaly_type === type).length}</b>
          </div>)}
        </section>
      </div>
    </>}
  </main>
}
function App() {
  const [page, setPage] = useState('home')
  const go = target => { setPage(target); window.scrollTo({top:0,behavior:'smooth'}) }
  return <><Header page={page} go={go}/>{page==='home'?<Home go={go}/>:page==='how'?<How/>:page==='about'?<About/>:page==='account'?<Account/>:<Demo/>}<footer className="footer"><div className="wrap footer-main"><div><Brand/><p>A health finance concept built around small steps and clearer choices.</p></div><div><button onClick={()=>go('how')}>How it works</button><button onClick={()=>go('about')}>About the project</button><button onClick={()=>go('demo')}>Explore demo</button></div></div><div className="wrap footer-bottom"><span>© 2026 Sikhwama. Concept prototype.</span><span>Made with purpose in Eswatini.</span></div></footer></>
}
export default App
