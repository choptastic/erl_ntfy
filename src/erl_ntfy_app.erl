%%%-------------------------------------------------------------------
%% @doc erl_ntfy public API
%% @end
%%%-------------------------------------------------------------------

-module(erl_ntfy_app).

-behaviour(application).

-export([start/2, stop/1]).

start(_StartType, _StartArgs) ->
    erl_ntfy_sup:start_link().

stop(_State) ->
    ok.

%% internal functions
