%%%-------------------------------------------------------------------
%% @doc erl_ntfy gen_server that publishes messages to an ntfy server.
%% @end
%%%-------------------------------------------------------------------

-module(erl_ntfy_srv).

-behaviour(gen_server).

%% API
-export([
    start_link/0,
    send/1,
    send/2,
    send/3
]).

%% gen_server callbacks
-export([
    init/1,
    handle_call/3,
    handle_cast/2,
    handle_info/2,
    terminate/2,
    code_change/3
]).

-define(SERVER, ?MODULE).
-define(MS_BETWEEN_SENDS, 100).

-record(state, {q=queue:new()}).
-record(msg, {message="", options=#{}}).

%%--------------------------------------------------------------------
%% API
%%--------------------------------------------------------------------

start_link() ->
    gen_server:start_link({local, ?SERVER}, ?MODULE, [], []).

send(Message) ->
    send(Message, #{}).

send(Message, Options) when is_map(Options) ->
    gen_server:call(?SERVER, {send, Message, Options}, infinity).

send(Title, Message, Options) when is_map(Options) ->
    send(Message, Options#{title => Title}).

%%--------------------------------------------------------------------
%% gen_server callbacks
%%--------------------------------------------------------------------

init([]) ->
    {ok, #state{}}.

handle_call({send, Message, Options}, _From, State) ->
    {ok, NewState} = queue(Message, Options, State),
    Reply = queued,
    {reply, Reply, NewState, ?MS_BETWEEN_SENDS};
handle_call(_Request, _From, State) ->
    {reply, {error, unknown_request}, State, ?MS_BETWEEN_SENDS}.

handle_cast(_Msg, State) ->
    {noreply, State, ?MS_BETWEEN_SENDS}.

%% this triggers from the ?MS_BETWEEN_SENDS
handle_info(timeout, State = #state{q=Q}) ->
    NewQ = case queue:out(Q) of
        {empty, Q} ->
            Q;
        {{value, Msg = #msg{message=Message, options=Options}}, NQ} ->
            spawn(fun() ->
                case push(Message, Options) of
                    {ok, _} ->
                        ok;
                    {error, Reason} ->
                        logger:warning("ntfy: failed to send message:~nMessage:~p~nReason:~p~n", [Msg, Reason])
                end
            end),
            NQ
    end,
    {noreply, State#state{q=NewQ}, ?MS_BETWEEN_SENDS}.

terminate(_Reason, _State) ->
    ok.

code_change(_OldVsn, State, _Extra) ->
    {ok, State}.

%%--------------------------------------------------------------------
%% Internal functions
%%--------------------------------------------------------------------

queue(Message, Options, State = #state{q=Q}) ->
    Msg = #msg{message=Message, options=Options},
    NewQ = queue:in(Msg, Q),
    NewState = State#state{q=NewQ},
    {ok, NewState}.

push(Message, Options) ->
    URL = url(Options),
    Headers = headers(Options),
    Body = to_binary(Message),
    Timeout = opt(timeout, Options),
    HTTPOpts = [
        {timeout, Timeout},
        {connect_timeout, Timeout}
    ],
    case httpc:request(post, {URL, Headers, "text/plain", Body}, HTTPOpts, []) of
        {ok, {{_, Code, _}, _RespHeaders, RespBody}} when Code >= 200, Code < 300 ->
            {ok, RespBody};
        {ok, {{_, Code, _}, _RespHeaders, RespBody}} ->
            {error, {http_error, Code, RespBody}};
        {error, Reason} ->
            {error, Reason}
    end.

url(Options) ->
    Server = string:trim(to_list(opt(server, Options)), trailing, "/"),
    Topic = uri_string:quote(to_list(opt(topic, Options))),
    Server ++ "/" ++ Topic.

headers(Options) ->
    lists:append([
        header("X-Title", opt(title, Options)),
        header("X-Priority", opt(priority, Options)),
        header("X-Tags", join_tags(opt(tags, Options))),
        auth_header(Options)
    ]).

header(_Name, undefined) ->
    [];
header(_Name, "") ->
    [];
header(Name, Value) ->
    [{Name, to_list(Value)}].

join_tags(undefined) ->
    undefined;
join_tags([]) ->
    undefined;
join_tags(Tags) when is_list(Tags) ->
    case io_lib:printable_unicode_list(Tags) of
        true ->
            unicode:characters_to_list(Tags);
        false ->
            string:join([to_list(Tag) || Tag <- Tags], ",")
    end;
join_tags(Tags) ->
    to_list(Tags).

auth_header(Options) ->
    Username = opt(username, Options),
    Password = opt(password, Options),
    case {present(Username), present(Password)} of
        {true, true} ->
            Credentials = to_list(Username) ++ ":" ++ to_list(Password),
            Encoded = binary_to_list(base64:encode(Credentials)),
            [{"Authorization", "Basic " ++ Encoded}];
        _ ->
            []
    end.

%% Key is expected to be the name of the config variable
opt(Key, Options) ->
    case maps:find(Key, Options) of
        {ok, Value} -> Value;
        error -> ntfy_config:Key()
    end.

present(undefined) -> false;
present("") -> false;
present(<<>>) -> false;
present(_) -> true.

to_list(Value) when is_binary(Value) ->
    unicode:characters_to_list(Value);
to_list(Value) when is_atom(Value) ->
    atom_to_list(Value);
to_list(Value) when is_integer(Value) ->
    integer_to_list(Value);
to_list(Value) when is_list(Value) ->
    unicode:characters_to_list(Value).

to_binary(Value) when is_binary(Value) ->
    Value;
to_binary(Value) ->
    unicode:characters_to_binary(to_list(Value)).
