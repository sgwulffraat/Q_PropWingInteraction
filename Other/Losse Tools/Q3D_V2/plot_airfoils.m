    cd('Storage');
    AF = importdata('RAE2822.dat');
    AF = AF.data;
    x  = AF(:,1);
    y  = AF(:,2);
    
    AF_ = importdata('NACA66.dat');
    AF_ = AF_.data;
    x_  = AF_(:,1);
    y_  = AF_(:,2);
    
    hold on
    scatter(x,y)
    scatter(x_,y_)
    
    
    