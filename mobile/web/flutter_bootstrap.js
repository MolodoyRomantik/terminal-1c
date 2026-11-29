{{flutter_js}}
{{flutter_build_config}}

for (const build of _flutter.buildConfig.builds) {
  if (build.mainJsPath) build.mainJsPath += '?v=notebook-2';
}

const host = document.getElementById('course-host');
const config = host ? {hostElement: host} : {};
_flutter.loader.load({
  config,
  onEntrypointLoaded: async (initializer) => {
    const engine = await initializer.initializeEngine(config);
    await engine.runApp();
  }
});
