import Link from "next/link";

const categories = [
  "Home repairs", "Cleaning", "Plumbing", "Electrical",
  "Transport", "Gardening", "Construction", "Professional services"
];

export default function HomePage() {
  return (
    <>
      <a className="skip-link" href="#main">Skip to content</a>
      <header style={{ background: "var(--surface)", borderBottom: "1px solid var(--line)" }}>
        <div className="container" style={{ minHeight: 68, display: "flex", alignItems: "center", justifyContent: "space-between", gap: 16 }}>
          <Link href="/" aria-label="Global Services Network home" style={{ fontWeight: 800, letterSpacing: "-.03em" }}>
            <span style={{ color: "var(--brand)" }}>Global</span> Services Network
          </Link>
          <nav aria-label="Main navigation" style={{ display: "flex", alignItems: "center", gap: 18, fontSize: 14 }}>
            <a href="#categories">Explore services</a>
            <a href="#providers">For providers</a>
          </nav>
        </div>
      </header>
      <main id="main">
        <section style={{ background: "linear-gradient(135deg, #e8f3ed, #f7faf8)", padding: "clamp(3rem, 8vw, 6rem) 0" }}>
          <div className="container" style={{ maxWidth: 900 }}>
            <p style={{ color: "var(--brand)", fontWeight: 700, fontSize: 13, letterSpacing: ".12em", textTransform: "uppercase" }}>Local skills. Trusted connections.</p>
            <h1 style={{ fontSize: "clamp(2.25rem, 7vw, 4.5rem)", lineHeight: 1.04, letterSpacing: "-.055em", maxWidth: 760, margin: "1rem 0" }}>Find the right local service provider.</h1>
            <p style={{ color: "var(--muted)", fontSize: "clamp(1rem, 2.5vw, 1.2rem)", lineHeight: 1.7, maxWidth: 650 }}>Discover skilled people and businesses, explain what you need, compare responses and choose who to work with.</p>
            <div style={{ display: "flex", flexWrap: "wrap", gap: 12, marginTop: 28 }}>
              <a href="#categories" style={{ background: "var(--brand)", color: "white", borderRadius: 9, padding: "13px 19px", fontWeight: 700 }}>Explore services</a>
              <a href="#providers" style={{ background: "white", border: "1px solid var(--line)", borderRadius: 9, padding: "13px 19px", fontWeight: 700 }}>Join as a provider</a>
            </div>
            <p style={{ marginTop: 20, color: "var(--muted)", fontSize: 13 }}>Starting in Papua New Guinea and the Pacific.</p>
          </div>
        </section>
        <section id="categories" className="container" style={{ padding: "3.5rem 0" }}>
          <div style={{ marginBottom: 22 }}>
            <p style={{ color: "var(--brand)", fontWeight: 700, fontSize: 12, letterSpacing: ".1em", textTransform: "uppercase" }}>Explore</p>
            <h2 style={{ fontSize: "clamp(1.6rem, 4vw, 2.25rem)", margin: "8px 0" }}>Services people need</h2>
            <p style={{ color: "var(--muted)", margin: 0 }}>A starting set of categories. Search and live listings will be added in the next milestone.</p>
          </div>
          <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(min(100%, 210px), 1fr))", gap: 12 }}>
            {categories.map((category) => <div key={category} style={{ background: "white", border: "1px solid var(--line)", borderRadius: 12, padding: "20px 18px", fontWeight: 700 }}>{category}</div>)}
          </div>
        </section>
        <section id="providers" style={{ background: "white", borderTop: "1px solid var(--line)", padding: "3rem 0" }}>
          <div className="container" style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(min(100%, 280px), 1fr))", gap: 28, alignItems: "center" }}>
            <div>
              <p style={{ color: "var(--brand)", fontWeight: 700, fontSize: 12, letterSpacing: ".1em", textTransform: "uppercase" }}>For service providers</p>
              <h2 style={{ fontSize: "clamp(1.6rem, 4vw, 2.25rem)", margin: "8px 0" }}>Make your skills easier to find.</h2>
              <p style={{ color: "var(--muted)", lineHeight: 1.7 }}>Create a profile, show the services you offer and respond to customer enquiries. Provider onboarding will open after the secure account and verification workflow is ready.</p>
            </div>
            <div style={{ background: "var(--canvas)", border: "1px solid var(--line)", borderRadius: 14, padding: 22 }}>
              <strong>Built around trust</strong>
              <ul style={{ color: "var(--muted)", lineHeight: 1.9, paddingLeft: 20 }}>
                <li>Clear provider identity and service details</li>
                <li>Verification with private supporting evidence</li>
                <li>Structured quotes and job progress</li>
                <li>Reviews tied to completed jobs</li>
              </ul>
            </div>
          </div>
        </section>
      </main>
      <footer style={{ borderTop: "1px solid var(--line)", padding: "24px 0", color: "var(--muted)", fontSize: 13 }}>
        <div className="container">© {new Date().getFullYear()} Global Services Network. Built for local service connections.</div>
      </footer>
    </>
  );
}