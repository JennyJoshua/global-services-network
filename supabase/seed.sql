-- Local reference data for the Global Services Network MVP.
-- Loaded by `supabase db reset`; this is not a production migration.
-- Keep stable slugs for URLs and API filters. Names/descriptions can be localized later.

begin;

insert into public.countries(code,name,default_currency,default_locale,is_active) values
('PG','Papua New Guinea','PGK','en-PG',true),
('FJ','Fiji','FJD','en-FJ',true),
('SB','Solomon Islands','SBD','en-SB',true),
('VU','Vanuatu','VUV','en-VU',true),
('WS','Samoa','WST','en-WS',true),
('TO','Tonga','TOP','en-TO',true),
('KI','Kiribati','AUD','en-KI',true),
('TV','Tuvalu','AUD','en-TV',true),
('NR','Nauru','AUD','en-NR',true),
('PW','Palau','USD','en-PW',true),
('MH','Marshall Islands','USD','en-MH',true),
('FM','Federated States of Micronesia','USD','en-FM',true),
('CK','Cook Islands','NZD','en-CK',true),
('NU','Niue','NZD','en-NU',true),
('AS','American Samoa','USD','en-AS',true),
('GU','Guam','USD','en-GU',true),
('MP','Northern Mariana Islands','USD','en-MP',true),
('NC','New Caledonia','XPF','fr-NC',true),
('PF','French Polynesia','XPF','fr-PF',true),
('WF','Wallis and Futuna','XPF','fr-WF',true)
on conflict(code) do update set
  name=excluded.name,
  default_currency=excluded.default_currency,
  default_locale=excluded.default_locale,
  is_active=true;

insert into public.service_categories(id,slug,name,description,display_order,is_active) values
('10000000-0000-4000-8000-000000000001','home-property','Home & Property','Repairs, cleaning and upkeep for homes and properties.',10,true),
('10000000-0000-4000-8000-000000000002','construction-trades','Construction & Trades','Building, renovation and skilled trade services.',20,true),
('10000000-0000-4000-8000-000000000003','automotive-transport','Automotive & Transport','Vehicle, marine, transport and delivery services.',30,true),
('10000000-0000-4000-8000-000000000004','business-professional','Business & Professional','Professional, advisory and operational services.',40,true),
('10000000-0000-4000-8000-000000000005','technology-digital','Technology & Digital','Technology support, software and digital creative services.',50,true),
('10000000-0000-4000-8000-000000000006','education-training','Education & Training','Tutoring, skills development and instruction.',60,true),
('10000000-0000-4000-8000-000000000007','events-hospitality','Events & Hospitality','Event, catering, venue and hospitality services.',70,true),
('10000000-0000-4000-8000-000000000008','personal-community','Personal & Community','Personal care and community support services.',80,true),
('10000000-0000-4000-8000-000000000009','agriculture-environment','Agriculture & Environment','Agriculture, fisheries and environmental services.',90,true)
on conflict(slug) do update set
  name=excluded.name,
  description=excluded.description,
  display_order=excluded.display_order,
  is_active=true;

insert into public.service_categories(id,parent_id,slug,name,description,display_order,is_active)
select v.id::uuid,p.id,v.slug,v.name,v.description,v.display_order,true
from (values
('11000000-0000-4000-8000-000000000001','plumbing','Plumbing','Water systems, pipes, drains and plumbing repairs.',10,'home-property'),
('11000000-0000-4000-8000-000000000002','electrical','Electrical','Electrical installation, repairs and maintenance.',20,'home-property'),
('11000000-0000-4000-8000-000000000003','cleaning','Cleaning','Residential and commercial cleaning services.',30,'home-property'),
('11000000-0000-4000-8000-000000000004','gardening-landscaping','Gardening & Landscaping','Garden care, landscaping and outdoor maintenance.',40,'home-property'),
('11000000-0000-4000-8000-000000000005','pest-control','Pest Control','Pest inspection and treatment services.',50,'home-property'),
('11000000-0000-4000-8000-000000000006','appliance-repair','Appliance Repair','Repair and maintenance of household appliances.',60,'home-property'),

('12000000-0000-4000-8000-000000000001','building-renovation','Building & Renovation','New builds, extensions and property renovations.',10,'construction-trades'),
('12000000-0000-4000-8000-000000000002','carpentry-joinery','Carpentry & Joinery','Timber construction, cabinetry and joinery.',20,'construction-trades'),
('12000000-0000-4000-8000-000000000003','roofing','Roofing','Roof installation, repair and weatherproofing.',30,'construction-trades'),
('12000000-0000-4000-8000-000000000004','painting-decorating','Painting & Decorating','Interior and exterior painting and finishing.',40,'construction-trades'),
('12000000-0000-4000-8000-000000000005','welding-metalwork','Welding & Metalwork','Fabrication, welding and metal repairs.',50,'construction-trades'),
('12000000-0000-4000-8000-000000000006','tiling-flooring','Tiling & Flooring','Tile installation and floor finishing.',60,'construction-trades'),

('13000000-0000-4000-8000-000000000001','vehicle-mechanics','Vehicle Mechanics','Vehicle servicing, diagnostics and mechanical repairs.',10,'automotive-transport'),
('13000000-0000-4000-8000-000000000002','auto-electrical','Auto Electrical','Vehicle wiring, batteries and electrical diagnostics.',20,'automotive-transport'),
('13000000-0000-4000-8000-000000000003','towing-recovery','Towing & Recovery','Vehicle towing and roadside recovery.',30,'automotive-transport'),
('13000000-0000-4000-8000-000000000004','transport-delivery','Transport & Delivery','Passenger transport, freight and local delivery.',40,'automotive-transport'),
('13000000-0000-4000-8000-000000000005','marine-repair','Marine Repair','Boat, outboard motor and marine equipment repairs.',50,'automotive-transport'),

('14000000-0000-4000-8000-000000000001','accounting-bookkeeping','Accounting & Bookkeeping','Bookkeeping, accounting support and tax preparation.',10,'business-professional'),
('14000000-0000-4000-8000-000000000002','legal-services','Legal Services','Legal support and professional legal services.',20,'business-professional'),
('14000000-0000-4000-8000-000000000003','business-consulting','Business Consulting','Business planning, operations and advisory support.',30,'business-professional'),
('14000000-0000-4000-8000-000000000004','marketing-sales','Marketing & Sales','Marketing strategy, promotion and sales support.',40,'business-professional'),
('14000000-0000-4000-8000-000000000005','translation-interpretation','Translation & Interpretation','Written translation and spoken interpretation.',50,'business-professional'),

('15000000-0000-4000-8000-000000000001','it-support-networking','IT Support & Networking','Device support, networks and technical troubleshooting.',10,'technology-digital'),
('15000000-0000-4000-8000-000000000002','web-software-development','Web & Software Development','Websites, software and application development.',20,'technology-digital'),
('15000000-0000-4000-8000-000000000003','graphic-design','Graphic Design','Branding, layout and digital design.',30,'technology-digital'),
('15000000-0000-4000-8000-000000000004','photography-video','Photography & Video','Photography, filming and video editing.',40,'technology-digital'),
('15000000-0000-4000-8000-000000000005','data-entry-admin','Data & Administrative Support','Data entry, document preparation and virtual assistance.',50,'technology-digital'),

('16000000-0000-4000-8000-000000000001','tutoring','Tutoring','School subject tutoring and academic support.',10,'education-training'),
('16000000-0000-4000-8000-000000000002','vocational-training','Vocational Training','Practical, technical and workplace skills training.',20,'education-training'),
('16000000-0000-4000-8000-000000000003','language-training','Language Training','Language lessons and communication coaching.',30,'education-training'),
('16000000-0000-4000-8000-000000000004','music-arts-instruction','Music & Arts Instruction','Music, visual arts and creative instruction.',40,'education-training'),

('17000000-0000-4000-8000-000000000001','catering','Catering','Food preparation and catering for events and groups.',10,'events-hospitality'),
('17000000-0000-4000-8000-000000000002','event-planning','Event Planning','Planning and coordination for events and ceremonies.',20,'events-hospitality'),
('17000000-0000-4000-8000-000000000003','venue-equipment-hire','Venue & Equipment Hire','Event venues, furniture and equipment hire.',30,'events-hospitality'),
('17000000-0000-4000-8000-000000000004','accommodation-services','Accommodation Services','Guest services, housekeeping and accommodation support.',40,'events-hospitality'),

('18000000-0000-4000-8000-000000000001','beauty-grooming','Beauty & Grooming','Hair, beauty and personal grooming services.',10,'personal-community'),
('18000000-0000-4000-8000-000000000002','fitness-coaching','Fitness & Coaching','Fitness instruction and personal coaching.',20,'personal-community'),
('18000000-0000-4000-8000-000000000003','childcare-family-support','Childcare & Family Support','Childcare and practical family support services.',30,'personal-community'),
('18000000-0000-4000-8000-000000000004','elder-support','Elder Support','Non-medical assistance and support for older people.',40,'personal-community'),

('19000000-0000-4000-8000-000000000001','farming-livestock','Farming & Livestock','Farm work, crop services and livestock support.',10,'agriculture-environment'),
('19000000-0000-4000-8000-000000000002','fisheries-aquaculture','Fisheries & Aquaculture','Fishing, aquaculture and marine resource services.',20,'agriculture-environment'),
('19000000-0000-4000-8000-000000000003','agricultural-equipment-repair','Agricultural Equipment Repair','Repair and maintenance of farm machinery and tools.',30,'agriculture-environment'),
('19000000-0000-4000-8000-000000000004','forestry-land-management','Forestry & Land Management','Land clearing, forestry and land care services.',40,'agriculture-environment'),
('19000000-0000-4000-8000-000000000005','waste-recycling','Waste & Recycling','Waste collection, disposal and recycling services.',50,'agriculture-environment')
) as v(id,slug,name,description,display_order,parent_slug)
join public.service_categories p on p.slug=v.parent_slug
on conflict(slug) do update set
  parent_id=excluded.parent_id,
  name=excluded.name,
  description=excluded.description,
  display_order=excluded.display_order,
  is_active=true;

commit;
