%%%-------------------------------------------------------------------
%% @doc erl_ntfy public API.
%% @end
%%%-------------------------------------------------------------------

-module(ntfy).

%% API
-export([
    start/0,
    sub_url/0,
    sub_url/1,
    sub_url/2,
    stop/0,
    send/1,
    send/2,
    send/3,
    send_topic/2,
    send_topic/3,
    send_topic/4
]).

%% @doc Start erl_ntfy and its dependencies.
start() ->
    application:ensure_all_started(erl_ntfy).

stop() ->
    application:stop(erl_ntfy).

%% @doc Send a notification using the configured defaults.
send(Message) ->
    erl_ntfy_srv:send(Message).

%% @doc Send a notification with options overriding ntfy.config settings.
send(Message, Options) when is_map(Options) ->
    erl_ntfy_srv:send(Message, Options);
%% @doc Send a notification with an explicit title.
send(Title, Message) ->
    erl_ntfy_srv:send(Title, Message, #{}).

%% @doc Send a notification with an explicit title and options.
send(Title, Message, Options) when is_map(Options) ->
    erl_ntfy_srv:send(Title, Message, Options).

send_topic(Topic, Message) ->
    send(Message,t_opt(Topic)).

send_topic(Topic, Title, Message) -> 
    send(Title, Message, t_opt(Topic)).

send_topic(Topic, Title, Message, Options) ->
    Options2 = Options#{topic=>Topic},
    send(Title, Message, Options2).

sub_url() ->
    Topic = ntfy_config:topic(),
    sub_url(Topic).

sub_url(Topic) ->
    Server = ntfy_config:server(),
    sub_url(Server, Topic).

sub_url("http://" ++ Server, Topic) ->
    sub_url(Server, Topic);
sub_url("https://" ++ Server, Topic) ->
    sub_url(Server, Topic);
sub_url(Server, Topic0) ->
    Topic = uri_string:quote(Topic0),
    "ntfy://" ++ Server ++ "/" ++ Topic.

%% topic option
t_opt(Topic) ->
    #{topic=>Topic}.
