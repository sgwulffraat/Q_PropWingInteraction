% Returns a random string consisting of alphanumeric characters
function str = randstr(num)

symbols = ['a':'z' 'A':'Z' '0':'9'];
idx = randi(numel(symbols),[1 num]);
str = symbols(idx);

end