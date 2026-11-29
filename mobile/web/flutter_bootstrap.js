{{flutter_js}}
{{flutter_build_config}}

const host = document.getElementById('course-host');
const config = host ? {hostElement: host} : {};
_flutter.loader.load({
  config,
  onEntrypointLoaded: async (initializer) => {
    const engine = await initializer.initializeEngine(config);
    await engine.runApp();
  }
});
