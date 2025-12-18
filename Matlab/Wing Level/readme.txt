
% In this folder 3 things an be done:

1:  CollectDataQ.m: creates the new design based on a baseline design
    This requires a file name of a converged initiator controller file
    which should be present in Data/Design/Initiator
    The shaft power ratio (phi), disk area ratio(A_ib/A_tot), and assumed
    cd should be specified. It writes 2 files to Data/Design/Modified, a
    modified initiator controller file and a file containing information
    about the design required for the Aero-propulsive module.

%2:  run_me_for_Winglevel_study_AS_analysis.m: runs the aero-structural tool
    Specify the base name of the file created by CollectDataQ.m or loop over 
    all designs presented.Indicate which props should be included in the 
    aerodynamic model ({}, {'ib', 'wt'})   

%3: run_me_toCollectResults.m: collects the results and stores in a dat file
