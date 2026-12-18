-module(ntfy_config).

-export([
    get/2,
    server/0,
    topic/0,
    username/0,
    password/0,
    title/0,
    priority/0,
    tags/0,
    timeout/0,
    time_between_sends/0
]).

server() ->
    get(server, "https://ntfy.sh").

topic() ->
    get(topic, "erl_ntfy").

username() ->
    get(username, undefined).

password() ->
    get(password, undefined).

title() ->
    get(title, undefined).

priority() ->
    get(priority, undefined).

tags() ->
    get(tags, []).

timeout() ->
    get(timeout, 10000).

time_between_sends() ->
    get(time_between_sends, 100).

get(Key, Default) ->
    application:get_env(erl_ntfy, Key, Default).
