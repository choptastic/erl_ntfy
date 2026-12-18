erl_ntfy
=====

A minimal Erlang interface for publishing notifications to ntfy (ntfy.sh or a
self-hosted server) using the built-in inets HTTP client.

Add to your App
---------------

```erlang
%% rebar.config
{deps, [erl_ntfy]}.
```

Configure
---------

Edit `ntfy.config` in the project root:

```erlang
[{erl_ntfy, [
    {server, "https://ntfy.sh"},
    {topic, "my-topic"},
    {username, undefined},
    {password, undefined},
    {title, undefined},
    {priority, default},
    {tags, []},
    {timeout, 10000},
    {time_between_sends, 100}
]}].
```

- `server` - base URL of the ntfy server
- `topic` - subscription topic to publish to
- `username` / `password` - HTTP Basic auth credentials, if the server needs
  them
- `title` - default notification title
- `priority` - ntfy priority (1-5 or min, low, default, high, urgent)
- `tags` - list of tags
- `timeout` - HTTP timeout in milliseconds
- `time_between_sends` - How many milliseconds between the system will send
  messages to the ntfy server.

Use
---

```erlang
1> ntfy:start().
{ok, [kernel,stdlib,inets,ssl,erl_ntfy]}
2> ntfy:send("Hello from Erlang").
queued
3> ntfy:send("Title", "Body").
queued
4> ntfy:send("Body", #{title => "Title", priority => high, tags => [warning]}).
queued
5> ntfy:send("Title", "Body", #{topic => "other-topic"}).
queued
```

License
-------

Copyright (c) 2026 Jesse Gumm
Apache 2 License
