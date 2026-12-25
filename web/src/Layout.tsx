import type { ReactElement } from "react";
import { Link, Outlet } from "react-router";

export default function Layout(): ReactElement {
  return (
    <div className="shell">
      <header className="top">
        <Link className="mark" to="/">
          SKID
        </Link>
        <nav className="nav">
          <Link to="/">Home</Link>
          <Link to="/privacy">Privacy</Link>
        </nav>
      </header>
      <Outlet />
      <footer className="foot">
        <p>Skid · com.triplens.skid</p>
        <p>
          <Link to="/privacy">Privacy Policy</Link>
        </p>
      </footer>
    </div>
  );
}
