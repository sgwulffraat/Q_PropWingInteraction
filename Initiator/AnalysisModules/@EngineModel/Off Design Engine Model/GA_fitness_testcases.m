% -------------------------------------------------------------------------
% GA_fitness_testcases(ch, testcase_name)
% purpose: 
% requires:
%            
% inputs:   ch (chromosome)
%           testcase_name (string that defines name of testcase)
% outputs:  
% 
% author:  Erwin Kok
% -------------------------------------------------------------------------
%% 

function [fitness] = GA_fitness_testcases(ch, testcase_name)

%initialize fitness
fitness = 0;

switch testcase_name
    case 'testcase1'
        fitness = sum(ch.^2);
        
    case 'testcase2'
        for j = 1:length(ch)-1
            dfitness = 100*(ch(j+1)-ch(j)^2)^2 + (ch(j)-1)^2;
            fitness = fitness + dfitness;
        end
        
    case 'testcase3'
        g(1) = max([0 2*ch(1)+2*ch(2)+ch(10)+ch(11)-10]);
        g(2) = max([0 2*ch(1)+2*ch(3)+ch(10)+ch(12)-10]);
        g(3) = max([0 2*ch(2)+2*ch(3)+ch(11)+ch(12)-10]);
        g(4) = max([0 -8*ch(1)+ch(10)]);
        g(5) = max([0 -8*ch(2)+ch(11)]);
        g(6) = max([0 -8*ch(3)+ch(12)]);
        g(7) = 100*max([0 -2*ch(4)-ch(5)+ch(10)]);
        g(8) = 100*max([0 -2*ch(6)-ch(7)+ch(11)]);
        g(9) = 100*max([0 -2*ch(8)-ch(9)+ch(12)]);
        g(10) = 10000*max([0 ch(1)-1]);
        g(11) = 10000*max([0 ch(2)-1]);
        g(12) = 10000*max([0 ch(3)-1]);
        g(13) = 10000*max([0 ch(4)-1]);
        g(14) = 10000*max([0 ch(5)-1]);
        g(15) = 10000*max([0 ch(6)-1]);
        g(16) = 10000*max([0 ch(7)-1]);
        g(17) = 10000*max([0 ch(8)-1]);
        g(18) = 10000*max([0 ch(9)-1]);
        g(19) = 10000*max([0 ch(10)-100]);
        g(20) = 10000*max([0 ch(11)-100]);
        g(21) = 10000*max([0 ch(12)-100]);
        g(22) = 10000*max([0 ch(13)-1]);

        penalty = sum(g.^2);
        fitness = 5.*sum(ch(1:4)) - 5.*sum(ch(1:4).^2) - sum(ch(5:13)) + penalty;
        
    case 'testcase4'
        g(1) = 10*max([0 -127+2*ch(1)^2+3*ch(2)^4+ch(3)+4*ch(4)^2+5*ch(5)]);
        g(2) = 10*max([0 -282+7*ch(1)+3*ch(2)+10*ch(3)^2+ch(4)-ch(5)]);
        g(3) = 10*max([0 -196+23*ch(1)+ch(2)^2+6*ch(6)^2-8*ch(7)]);
        g(4) = 10*max([0 4*ch(1)^2+ch(2)^2-3*ch(1)*ch(2)+2*ch(3)^2+5*ch(6)-11*ch(7)]);
        g(5) = max([0 ch(1)-10]);
        g(6) = max([0 ch(2)-10]);
        g(7) = max([0 ch(3)-10]);
        g(8) = max([0 ch(4)-10]);
        g(9) = max([0 ch(5)-10]);
        g(10) = max([0 ch(6)-10]);
        g(11) = max([0 ch(7)-10]);
        g(12) = max([0 -ch(1)-10]);
        g(13) = max([0 -ch(2)-10]);
        g(14) = max([0 -ch(3)-10]);
        g(15) = max([0 -ch(4)-10]);
        g(16) = max([0 -ch(5)-10]);
        g(17) = max([0 -ch(6)-10]);
        g(18) = max([0 -ch(7)-10]);

        penalty = sum(g.^2);
        fitness = (ch(1)-10)^2 + 5*(ch(2)-12)^2 + ch(3)^4 + 3*(ch(4)-11)^2 + ...
            10*ch(5)^6 + 7*ch(6)^2 + ch(7)^4 - 4*ch(6)*ch(7) - 10*ch(6) - ...
            8*ch(7) + penalty;
end
end