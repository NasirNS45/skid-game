import { useEffect, type ReactElement } from "react";
import { Link } from "react-router";

export default function HomePage(): ReactElement {
  useEffect(() => {
    document.title = "Skid";
  }, []);

  return (
    <main className="home">
      <img
        className="hero"
        src="/hero.png"
        alt="Top-down cyan car drifting with neon trails and the SKID wordmark"
      />
      <h1>Stay sideways.</h1>
      <p className="lede">
        One-thumb neon arcade drifting. Graze the inside line, stack heat, and
        chase one more sector.
      </p>
      <p className="soon">Coming to Google Play</p>
      <p>
        <Link className="ghost" to="/privacy">
          Privacy Policy
        </Link>
      </p>
    </main>
  );
}
