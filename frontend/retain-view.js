// Keep the last complete view on screen while a route fetches its replacement.
// The initial load still renders the app's own loading state.
export default function retainViewWhileLoading(component) {
  const render = component.render;
  let hasCompleteView = false;

  component.render = function () {
    const main = this.root?.querySelector('main');
    if (hasCompleteView && this.state.loading && main) {
      main.setAttribute('aria-busy', 'true');
      return;
    }

    render.call(this);
    if (!this.state.loading) hasCompleteView = true;
  };

  return component;
}
