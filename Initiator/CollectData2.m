sheet = xlsread('collectedOutputs');

designs = {'TP_high_ref', 'TP_tip_high_01_kink0_ATRairfoil',  'TP_tip_high_02_kink0_ATRairfoil', 'TP_tip_high_03_kink0_ATRairfoil'};

for i =1:length(designs)
   design = designs{i} ;



    figure(26) = openfig(sprintf('HybridRuns/Data/Figures/%s/Drag breakdown.fig', design));

    C = load(sprintf('%s-converged', design));

    obj.Controller = C.C;
    obj.Aircraft = C.C.Aircraft;

    a = C.C.Aircraft.Name;

    Out(i) = CollectData(obj,a);
    close all
    
end

writetable(struct2table(Out),'collectedOutputs.xlsx');