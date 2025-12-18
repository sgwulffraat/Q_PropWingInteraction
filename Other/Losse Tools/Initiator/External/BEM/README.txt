-- READ ME --
Calculation of propeller characteristics based on the Blade Element
Method model of L.L.M. Veldhuis in Mathcad
--

NOTES 
- Tis BEM code is originally developed in MathCad and then converted into MATLAB. 
Therefore some of the files in this folder are the original ones which can be opened with MathCad. 
- Original propellerdata and airfoil for the dehavilland beaver
- The Initiator implementation of this code is found in AnalysisModules/@PropellerModel

-- Input Files --

01. airfoil.dat
This file contains [alfa cl cd] values of the propeller airfoil. 
It is assumed that the propeller uses the same aerfoil along the propeller radius

02. propellerdata.dat
This file contains [r/R c/R beta] values of the propeller. 
Beta is the local blade pitch angle. 

-- Outputs -- 
The program is able to have the following outputs:
01. Blade geometry plot
02. Airfoil lift and drag polars
03. Plots of phi, total velocity, Re, cl/cd, axial/tangential inflow factors
04. Blade distributions of cl,cd,normal force, axial/swirl velocities, total/static pressure rise, swirl angle
05. Table with radial output data: alpha, cl, cd, axial/tangential inflow factors
06. Coefficients Tc, Ct, Qc, Pc, Cp, CNp, eff
