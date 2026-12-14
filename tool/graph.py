"""Refresh the local Graphify AST graph and resolve Dart project imports."""
import json
import re
import subprocess
from pathlib import Path

root = Path(__file__).resolve().parents[1]
output = root / 'graphify-out'
output.mkdir(exist_ok=True)
(output / '.graphify_root').write_text(str(root), encoding='utf-8')
subprocess.run(['graphify', 'update', '.', '--force'], cwd=root, check=True)
path = output / 'graph.json'
graph = json.loads(path.read_text(encoding='utf-8'))
files = {n['source_file']: n['id'] for n in graph['nodes']
         if n.get('source_file') and n['label'] == Path(n['source_file']).name}
edges = graph['links']
existing = {(e['source'], e['target'], e['relation']) for e in edges}


def connect(source, target, line, relation):
    if source not in files or target not in files:
        return
    key = files[source], files[target], relation
    if key in existing:
        return
    existing.add(key)
    edges.append(dict(source=key[0], target=key[1], relation=relation, weight=1,
                      confidence='EXTRACTED', confidence_score=1, source_file=source,
                      source_location=f'L{line}', context='import' if relation == 'imports' else 'documentation'))


for file in files:
    if not file.endswith(('.dart', '.md')) or not (root / file).is_file():
        continue
    for i, line in enumerate((root / file).read_text(encoding='utf-8').splitlines(), 1):
        if file.endswith('.md'):
            for ref in re.findall(r'`([\w./-]+\.dart)`', line):
                connect(file, ref, i, 'references')
        elif line.lstrip().startswith(('import ', 'export ', 'if (dart.library.')):
            for ref in re.findall(r"'([^']+\.dart)'", line):
                if ref.startswith('package:sudoaptku/'):
                    target = 'lib/' + ref.split('/', 1)[1]
                elif ':' not in ref:
                    target = (root / file).parent.joinpath(ref).resolve().relative_to(root).as_posix()
                else:
                    continue
                connect(file, target, i, 'imports')

path.write_text(json.dumps(graph, ensure_ascii=False), encoding='utf-8')
subprocess.run(['graphify', 'cluster-only', '.', '--no-label'], cwd=root, check=True)
