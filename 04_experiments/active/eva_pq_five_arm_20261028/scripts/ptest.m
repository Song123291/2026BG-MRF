function ptest()
% ptest -- can this machine run a thread-based pool, and does Java work in
% the thread workers (the anisotropy engine calls java.security.MessageDigest)?
try
    p = parpool('Threads', 8);
    fprintf('THREAD POOL OK: %d workers\n', p.NumWorkers);
    r = zeros(1,8);
    parfor i = 1:8
        md = java.security.MessageDigest.getInstance('SHA-256');
        d = md.digest(uint8(i));
        u = typecast(d,'uint8');
        r(i) = double(u(1));
    end
    fprintf('JAVA IN THREAD WORKERS OK: %s\n', mat2str(r));
    delete(p);
catch err
    fprintf('THREAD POOL PROBLEM: %s | %s\n', err.identifier, err.message);
end
end
