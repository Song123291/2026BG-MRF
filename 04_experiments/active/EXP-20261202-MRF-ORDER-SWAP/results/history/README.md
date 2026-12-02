# THE FIRST FORMAL RUN (V1 CONTAMINATED) -- KEPT AS EVIDENCE

**THIS RUN IS NOT THE ROUND's RESULT.**  IT IS KEPT BECAUSE IT CONTAINS AN
**ACCIDENTALLY VALID, INDEPENDENT** SINGLE-FACTOR STAGE-ORDER CONTRAST.

**WHAT HAPPENED**: the variant table gave `V1_swap78` the **coarse** step grid
as well as the swapped stage order ⇒ its "stage order" contrast also changed
the grid ⇒ it was **TWO factors**, not one.  The independent checker caught it
through the `n_grid` column that every row carries.

**WHY IT IS STILL EVIDENCE**: `V1_swap78` and `V2_grid_coarse` carry the
**SAME** configuration (the coarse grid) and differ **ONLY** in the stage
order ⇒ **their comparison IS a valid single-factor stage-order contrast**,
and it is **9/9 pairs BIT-IDENTICAL** (the largest relative difference is
**exactly 0**).

⇒ **AN INDEPENDENT EMPIRICAL CONFIRMATION OF THE STRUCTURAL ARGUMENT**,
OBTAINED BY ACCIDENT, AT A DIFFERENT GRID POINT THAN THE ROUND's OWN
STAGE-ORDER CONTRAST.

**THE ROUND's OWN RESULT** IS THE RE-RUN WITH THE CORRECTED VARIANT TABLE
(`results/per_case.csv`); ITS IDENTITY IS THE ONE IN `protocol/`.
