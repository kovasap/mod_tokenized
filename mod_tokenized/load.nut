// Ordered module loader for mod_tokenized (Normal QueueBucket)

// 1. Configuration & constants
::include("mod_tokenized/config/tokens");
::include("mod_tokenized/config/stats");

// 2. MSU Settings & Tooltips
::includeFiles(::IO.enumerateFiles("mod_tokenized/msu"));

// 3. Core systems (token helpers, deterministic combat math, debug helpers)
::include("mod_tokenized/tokens/token_api");
::include("mod_tokenized/combat/combat_resolver");
::include("mod_tokenized/ui/token_overlay");
::include("mod_tokenized/debug/debug_tools");

// 4. Gameplay hooks
::includeFiles(::IO.enumerateFiles("mod_tokenized/hooks/entity"));
::includeFiles(::IO.enumerateFiles("mod_tokenized/hooks/skills"));
::includeFiles(::IO.enumerateFiles("mod_tokenized/hooks/ai"));
::includeFiles(::IO.enumerateFiles("mod_tokenized/hooks/ui"));
