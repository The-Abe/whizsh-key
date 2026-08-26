# Whizsh-key example configuration
# Format: <key>:<label>[:<command>]
# Submenus use 2-space indentation
# Hotkeys must be single alphanumeric characters [0-9a-zA-Z]
# Use {cursor} in commands to set cursor position after insertion

g:Git:
  s:Status:git status
  c:Commit:git commit
  p:Push:git push
  l:Log:git log --oneline -20
  d:Diff:git diff
  a:Add all:git add -A

d:Docker:
  c:Containers:docker ps
  i:Images:docker images
  l:Logs:docker logs -f {cursor}
  b:Build:docker build -t {cursor} .
  r:Run:docker run -it {cursor}

f:Files:
  l:List:ls -la
  t:Tree:tree
  f:Find:find . -name "{cursor}"
  g:Grep:grep -rn "{cursor}" .

n:Network:
  i:IP addr:ip addr
  s:Netstat:netstat -tuln
  p:Ping:ping {cursor}
  c:Curl:curl -v {cursor}

k:Kubernetes:
  g:Get pods:kubectl get pods
  d:Describe:kubectl describe {cursor}
  l:Logs:kubectl logs -f {cursor}
  e:Exec:kubectl exec -it {cursor} -- /bin/sh

r:Reload config:whizsh-key-reload
v:Validate config:whizsh-key-validate
