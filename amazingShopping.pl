% Description:
% System that models a store called "Amazing Shopping!" with user registration,
% product catalog, dynamic purchases and consumer profile analysis
% based on income and expenses

% Dynamic facts

:- dynamic user/4.      % user(Name, Age, EmploymentStatus, MonthlyIncome)
:- dynamic purchase/5.  % purchase(User, ProductID, Quantity, PaymentMethod, Month)

% Static facts (Product Catalog)
% Products are defined as -> product(ID, Name, Category, Price, Type)
%
% Product types:
%   necessary       -> Basic necessities
%   superfluous     -> Desirable but unnecessary
%   luxury          -> High price / Luxury
%   collectible     -> Collectible item
%   digital         -> Digital product / service

product(p001, white_tshirt,         clothing,      9.99,  necessary).
product(p002, collectible_figure,   collectibles, 49.99,  collectible).
product(p003, new_videogame,        videogames,   69.99,  superfluous).
product(p004, dlc_expansion,        videogames,   24.99,  digital).
product(p005, brand_sneakers,       clothing,    129.99,  luxury).
product(p006, limited_edition_figure,collectibles,199.99, collectible).
product(p007, grocery_basket,       food,         60.00,  necessary).
product(p008, series_subscription,  videogames,   14.99,  digital).
product(p009, gift_card,            leisure,      50.00,  superfluous).
product(p010, headphones,           technology,   89.99,  superfluous).

% Constants (Spending thresholds)

% Maximum percentage of income that can be spent on non-essentials
% without being considered a risk consumer (40%)
superfluous_threshold(40).

% Minimum number of collectible items in a month to be considered a collector
collector_threshold(3).

% Minimum number of impulse purchases for "addict" profile
addiction_threshold(5).

% Percentage of income considered healthy total spending (80%)
% If you spend less than 80% of your income, you are saving
savings_threshold(80).

% Some extra static facts
store_name('Amazing Shopping!').
current_month(5).
system_version(1.0).

% Step-by-step interactive user registration
register_user_interactive(Name) :-
    write('Age: '), read(Age),
    write('Employment status: '), read(Employment),
    write('Monthly income: '), read(Income),
    register_user(Name, Age, Employment, Income).

% User management (Dynamic)
% Register a new user
register_user(Name, Age, Employment, Income) :-
    retractall(user(Name, _, _, _)),
    assert(user(Name, Age, Employment, Income)),
    write('User registered successfully: '), write(Name), nl,
    write('Age: '), write(Age), write(' years'), nl,
    write('Employment: '), write(Employment), nl,
    write('Monthly income: '), write(Income), write(' Euros'), nl, nl.

% Purchase management (Dynamic facts)
% Make a purchase for a user

make_purchase_interactive(User) :-
    show_catalog,
    write('Product ID: '), read(ID),
    write('Quantity: '), read(Quantity),
    write('Payment method: '), read(Payment),
    current_month(Month),
    make_purchase(User, ID, Quantity, Payment, Month).

make_purchase(User, ProductID, Quantity, PaymentMethod, Month) :-
    (product(ProductID, Name, _, Price, _) ->
        Total is Price * Quantity,
        assert(purchase(User, ProductID, Quantity, PaymentMethod, Month)),
        write('Purchase completed: '), write(Name),
        write(' x'), write(Quantity),
        write(' - '), write(Total), write(' Euros'), nl
    ;
        write('ERROR: Product not found.'), nl
    ).

% Catalog

show_catalog :-
    write('Product Catalog'), nl, nl,
    write('ID     Price      Name'), nl,
    write('--------------------------------'), nl,
    forall(product(ID, Name, _, Price, _),
           (write(ID), write('   '), write(Price), write(' Euros   '), write(Name), nl)).

% Auxiliary calculations

sum_list([], 0).
sum_list([H|T], Total) :-
    sum_list(T, Sub),
    Total is Sub + H.

total_spending_month(User, Month, Total) :-
    findall(T, (purchase(User, ID, Qty, _, Month),
                product(ID, _, _, P, _), T is P * Qty), List),
    sum_list(List, Total).

spending_by_type_month(User, Type, Month, Total) :-
    findall(T, (purchase(User, ID, Qty, _, Month),
                product(ID, _, _, P, Type), T is P * Qty), List),
    sum_list(List, Total).

units_by_type(User, Type, Month, N) :-
    findall(Qty, (purchase(User, ID, Qty, _, Month),
                  product(ID, _, _, _, Type)), L),
    sum_list(L, N).

superfluous_percentage(User, Month, Perc) :-
    user(User, _, _, Income),
    Income > 0,
    spending_by_type_month(User, superfluous, Month, G1),
    spending_by_type_month(User, digital, Month, G2),
    spending_by_type_month(User, luxury, Month, G3),
    Total is G1 + G2 + G3,
    Perc is (Total / Income) * 100.

total_spending_percentage(User, Month, Perc) :-
    user(User, _, _, Income),
    Income > 0,
    total_spending_month(User, Month, G),
    Perc is (G / Income) * 100.

% Consumer profiles

consumer_profile(User, Month, rational) :-
    user(User, _, _, _),
    superfluous_percentage(User, Month, P),
    superfluous_threshold(U),
    P =< U.

consumer_profile(User, Month, impulsive) :-
    user(User, _, _, _),
    superfluous_percentage(User, Month, P),
    superfluous_threshold(U),
    P > U.

consumer_profile(User, Month, collector) :-
    user(User, _, _, _),
    units_by_type(User, collectible, Month, N),
    collector_threshold(U),
    N >= U.

consumer_profile(User, Month, wasteful) :-
    user(User, _, _, Income),
    Income > 0,
    total_spending_month(User, Month, G),
    G > Income.

consumer_profile(User, Month, addicted) :-
    user(User, _, _, _),
    units_by_type(User, superfluous, Month, NS),
    units_by_type(User, digital, Month, ND),
    units_by_type(User, luxury, Month, NL),
    Total is NS + ND + NL,
    addiction_threshold(U),
    Total >= U.

consumer_profile(User, Month, saver) :-
    user(User, _, _, _),
    total_spending_percentage(User, Month, P),
    savings_threshold(U),
    P < U.

% Recommendations

advice_for_profile(rational,    'Excellent financial control. Keep it up').
advice_for_profile(saver,       'You are saving. Good job').
advice_for_profile(impulsive,   'Consider reducing the number of purchases').
advice_for_profile(collector,   'Control your spending on collectibles').
advice_for_profile(wasteful,    'ALERT: You are spending more than you earn monthly').
advice_for_profile(addicted,    'ALERT: Problematic consumption pattern detected').

% Finalize purchases and generate report

finalize_purchases(User, Month) :-
    write('Thank you for shopping at Amazing Shopping, '), write(User), write('!'), nl,
    write('Processing your consumer profile analysis...'), nl, nl,
    
    total_spending_month(User, Month, Spending),
    total_spending_percentage(User, Month, TotalPerc),
    superfluous_percentage(User, Month, SuperPerc),
    user(User, Age, Employment, Income),
    Savings is Income - Spending,
    
    write('--------------- Consumption Report ---------------'), nl,
    write('User        : '), write(User), write(' ('), write(Age), write(' years)'), nl,
    write('Employment  : '), write(Employment), nl,
    write('Income      : '), write(Income), write(' Euros/month'), nl,
    write('Total spent : '), write(Spending), write(' Euros ('), write(TotalPerc), write('%)'), nl,
    write('Non-essentials: '), write(SuperPerc), write('%'), nl,
    write('Est. savings: '), write(Savings), write(' Euros'), nl, nl,
    
    write('Detected consumer profiles:'), nl,
    forall(consumer_profile(User, Month, Profile),
           (write('   -> '), write(Profile), nl)),
    
    write('Recommendations:'), nl,
    forall((consumer_profile(User, Month, Profile), advice_for_profile(Profile, Advice)),
           (write('   * '), write(Advice), nl)),
    write('-------------------------------------------------'), nl, nl.

% System interaction

start_system :-
    write('Welcome to Amazing Shopping'), nl,
    write('------------------------------------'), nl, nl,
    write('Please enter your name: '),
    read(Name),
    (user(Name, _, _, _) ->
        write('Welcome back, '), write(Name), nl;
        write('User not found. Let\'s register you...'), nl, nl,
        register_user_interactive(Name)
    ),
    purchase_menu(Name).

% Menu to make purchases
purchase_menu(User) :-
    repeat,
    write('What would you like to do?'), nl,
    write('   1. Make a purchase'), nl,
    write('   2. View catalog'), nl,
    write('   3. Finish shopping and view my profile'), nl,
    write('   0. Exit'), nl,
    write('Option: '), read(Option),
    (Option = 1 -> make_purchase_interactive(User), fail;
     Option = 2 -> show_catalog, fail;
     Option = 3 -> current_month(Month), finalize_purchases(User, Month), !;
     Option = 0 -> write('See you soon!'), nl, !;
     write('Invalid option.'), nl, fail).
