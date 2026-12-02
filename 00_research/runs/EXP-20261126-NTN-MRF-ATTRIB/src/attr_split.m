% identity_group: EST

function [Hc, info] = attr_split(de, ne, gains, N, M)
%ATTR_SPLIT -- THE ENERGY-PRESERVING FRACTIONAL-BIN SPLIT: THE CONTINUOUS
%TRUTH's REPRESENTATION ON THE CANDIDATE GRID.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% THE CONTINUOUS TRUTH HAS A RAY AT THE **CONTINUOUS** GRID POSITION
% (de, ne) (de IN DELAY SAMPLES, ne IN DOPPLER BINS). THE PROGRAM's OWN
% TARGET ROUNDS IT (round(de), round(ne)) AND PUTS THE WHOLE GAIN THERE.
% THIS FUNCTION KEEPS THE FRACTIONAL PART:
%
%   fd = floor(de), fr = de - fd      (fr IN [0,1))
%   fn = floor(ne), rn = ne - fn      (rn IN [0,1))
%
% AND SPREADS THE GAIN OVER THE FOUR CELLS (fd,fn), (fd,fn+1), (fd+1,fn),
% (fd+1,fn+1) WITH THE WEIGHTS
%
%   sqrt(1-fr)*sqrt(1-rn), sqrt(fr)*sqrt(1-rn),
%   sqrt(1-fr)*sqrt(rn),      sqrt(fr)*sqrt(rn).
%
% THE FOUR SQUARED WEIGHTS SUM TO **EXACTLY 1**, SO THE ENERGY IS
% PRESERVED: ||Hc||^2 == ||H_rounded||^2 (GATE M2). AND WHEN fr = rn = 0
% THE WEIGHT IS EXACTLY 1 ON (fd,fn) AND EXACTLY 0 ELSEWHERE, SO **Hc IS
% BITWISE THE ROUNDED PATH MAP** (GATE M1) -- THAT IS WHAT MAKES THE
% ON-GRID BITWISE GATE POSSIBLE.
%
% THE MODEL IS THE **'split' MODEL OF THE EXP-20261122-NTN-CFORESID
% ROUND** (THE SAME CONVENTION, NOT A NEW ONE).
%
% de, ne, gains ARE IN THE **GRID DOMAIN** (THE SCENE'S OWN RATIOS), SO
% THE ON-GRID TEST CAN SET THEM TO EXACT INTEGERS. THE PHYSICAL ROUND
% TRIP (delay_s/ts) IS **NOT** EXACTLY AN INTEGER EVEN FOR AN "ON-GRID"
% DELAY, AND THAT IS A REGISTERED FLOATING-POINT FACT (SEE THE CARD).
%
% NO NON-ASCII LITERAL APPEARS IN THIS SOURCE.
de = de(:); ne = ne(:); gains = gains(:);
np = numel(de);
assert(numel(ne)==np && numel(gains)==np,'ATTR:SPLIT','the length mismatch');
Hc = complex(zeros(N,M));
frac_d = zeros(np,1); frac_n = zeros(np,1);
for p = 1:np
    fd = floor(de(p)); fr = de(p) - fd;
    fn = floor(ne(p)); rn = ne(p) - fn;
    assert(fd>=0 && fd+1<=M,'ATTR:SPLIT','the delay %g is outside the grid',de(p));
    assert(fn>=floor(-N/2) && fn+1<=ceil(N/2),'ATTR:SPLIT', ...
        'the Doppler %g is outside the grid',ne(p));
    w00 = sqrt(1-fr)*sqrt(1-rn);
    w10 = sqrt(fr)*sqrt(1-rn);
    w01 = sqrt(1-fr)*sqrt(rn);
    w11 = sqrt(fr)*sqrt(rn);
    g = gains(p);
    r0 = mod(fn,N)+1;   r1 = mod(fn+1,N)+1;
    c0 = fd+1;          c1 = fd+2;
    Hc(r0,c0) = Hc(r0,c0) + g*w00;
    Hc(r0,c1) = Hc(r0,c1) + g*w01;
    Hc(r1,c0) = Hc(r1,c0) + g*w10;
    Hc(r1,c1) = Hc(r1,c1) + g*w11;
    frac_d(p) = fr; frac_n(p) = rn;
end
info = struct();
info.n_paths = np;
info.frac_delay = frac_d;
info.frac_doppler = frac_n;
info.n_occupied_cells = nnz(Hc);
info.energy = sum(abs(Hc(:)).^2);
info.max_abs_frac_delay = max(abs(frac_d));
info.max_abs_frac_doppler = max(abs(frac_n));
end
