/* Remounts on each navigation, so a page fades in instead of snapping into place. */
export default function Template({ children }: { children: React.ReactNode }) {
  return <div className="motion-safe:animate-in motion-safe:fade-in-0 motion-safe:duration-300">{children}</div>;
}
