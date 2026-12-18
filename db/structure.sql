SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: cycles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cycles (
    id bigint NOT NULL,
    cycle_number integer NOT NULL,
    contribution_starts_on date NOT NULL,
    contribution_ends_on date NOT NULL,
    dispatch_due_on date NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT cycles_dispatch_matches_anchor CHECK ((dispatch_due_on = (('2026-05-06'::date + (((cycle_number - 1))::double precision * '4 mons'::interval)))::date)),
    CONSTRAINT cycles_end_before_dispatch CHECK ((contribution_ends_on = (dispatch_due_on - 1))),
    CONSTRAINT cycles_number_positive CHECK ((cycle_number > 0)),
    CONSTRAINT cycles_start_matches_dispatch CHECK ((contribution_starts_on = ((dispatch_due_on - '4 mons'::interval))::date))
);


--
-- Name: cycles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cycles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cycles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cycles_id_seq OWNED BY public.cycles.id;


--
-- Name: fines; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.fines (
    id bigint NOT NULL,
    member_id bigint NOT NULL,
    monthly_contribution_id bigint NOT NULL,
    amount numeric(10,2) NOT NULL,
    assessed_on date NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: fines_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.fines_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: fines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.fines_id_seq OWNED BY public.fines.id;


--
-- Name: leadership_appointments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.leadership_appointments (
    id bigint NOT NULL,
    member_id bigint NOT NULL,
    "position" character varying NOT NULL,
    start_date date NOT NULL,
    end_date date,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT valid_leadership_appointment_dates CHECK (((end_date IS NULL) OR (end_date >= start_date))),
    CONSTRAINT valid_leadership_position CHECK ((("position")::text = ANY ((ARRAY['chairperson'::character varying, 'vice_chairperson'::character varying, 'treasurer'::character varying, 'secretary'::character varying])::text[])))
);


--
-- Name: leadership_appointments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.leadership_appointments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: leadership_appointments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.leadership_appointments_id_seq OWNED BY public.leadership_appointments.id;


--
-- Name: member_credit_transactions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_credit_transactions (
    id bigint NOT NULL,
    member_id bigint NOT NULL,
    transaction_type character varying NOT NULL,
    amount numeric(10,2) NOT NULL,
    transaction_date date NOT NULL,
    description character varying,
    payment_id bigint,
    monthly_contribution_id bigint,
    fine_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT member_credit_transactions_amount_positive CHECK ((amount > (0)::numeric)),
    CONSTRAINT member_credit_transactions_valid_relationships CHECK (((((transaction_type)::text = 'credit'::text) AND (payment_id IS NOT NULL) AND (monthly_contribution_id IS NULL) AND (fine_id IS NULL)) OR (((transaction_type)::text = 'debit'::text) AND (payment_id IS NULL) AND (((monthly_contribution_id IS NOT NULL) AND (fine_id IS NULL)) OR ((monthly_contribution_id IS NULL) AND (fine_id IS NOT NULL)))))),
    CONSTRAINT member_credit_transactions_valid_type CHECK (((transaction_type)::text = ANY ((ARRAY['credit'::character varying, 'debit'::character varying])::text[])))
);


--
-- Name: member_credit_transactions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_credit_transactions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_credit_transactions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_credit_transactions_id_seq OWNED BY public.member_credit_transactions.id;


--
-- Name: members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.members (
    id bigint NOT NULL,
    membership_number character varying NOT NULL,
    full_name character varying NOT NULL,
    phone_number character varying NOT NULL,
    date_joined date NOT NULL,
    status character varying DEFAULT 'active'::character varying NOT NULL,
    user_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: members_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.members_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: members_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.members_id_seq OWNED BY public.members.id;


--
-- Name: membership_applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.membership_applications (
    id bigint NOT NULL,
    full_name character varying NOT NULL,
    phone_number character varying NOT NULL,
    email_address character varying NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    reviewed_by_id bigint,
    reviewed_at timestamp(6) without time zone,
    activated_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    activation_token_digest character varying,
    activation_token_expires_at timestamp(6) without time zone,
    activated_user_id bigint
);


--
-- Name: membership_applications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.membership_applications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: membership_applications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.membership_applications_id_seq OWNED BY public.membership_applications.id;


--
-- Name: membership_number_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.membership_number_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: monthly_contributions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.monthly_contributions (
    id bigint NOT NULL,
    member_id bigint NOT NULL,
    contribution_month date NOT NULL,
    amount_due numeric(10,2) DEFAULT 2000.0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: monthly_contributions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.monthly_contributions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: monthly_contributions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.monthly_contributions_id_seq OWNED BY public.monthly_contributions.id;


--
-- Name: payment_allocations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payment_allocations (
    id bigint NOT NULL,
    payment_id bigint NOT NULL,
    allocatable_type character varying NOT NULL,
    allocatable_id bigint NOT NULL,
    amount numeric(10,2) NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    payment_distribution_id bigint NOT NULL
);


--
-- Name: payment_allocations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.payment_allocations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: payment_allocations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.payment_allocations_id_seq OWNED BY public.payment_allocations.id;


--
-- Name: payment_distributions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payment_distributions (
    id bigint NOT NULL,
    payment_id bigint NOT NULL,
    member_id bigint NOT NULL,
    amount numeric(10,2) NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT payment_distributions_amount_positive CHECK ((amount > (0)::numeric))
);


--
-- Name: payment_distributions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.payment_distributions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: payment_distributions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.payment_distributions_id_seq OWNED BY public.payment_distributions.id;


--
-- Name: payments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payments (
    id bigint NOT NULL,
    member_id bigint NOT NULL,
    amount numeric(10,2) NOT NULL,
    payment_date date NOT NULL,
    payment_method character varying NOT NULL,
    reference_number character varying,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    verified_at timestamp(6) without time zone,
    verified_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    received_amount numeric(10,2),
    reviewed_by_id bigint,
    reviewed_at timestamp(6) without time zone
);


--
-- Name: payments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.payments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: payments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.payments_id_seq OWNED BY public.payments.id;


--
-- Name: rotation_schedules; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rotation_schedules (
    id bigint NOT NULL,
    dispatch_amount numeric(10,2) NOT NULL,
    status character varying DEFAULT 'preparing'::character varying NOT NULL,
    started_at timestamp(6) without time zone,
    started_by_id bigint,
    completed_at timestamp(6) without time zone,
    completed_by_id bigint,
    cancelled_at timestamp(6) without time zone,
    cancelled_by_id bigint,
    cancellation_reason text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT rotation_schedules_amount_positive CHECK ((dispatch_amount > (0)::numeric)),
    CONSTRAINT rotation_schedules_valid_lifecycle CHECK (((((status)::text = 'preparing'::text) AND (started_at IS NULL) AND (started_by_id IS NULL) AND (completed_at IS NULL) AND (completed_by_id IS NULL) AND (cancelled_at IS NULL) AND (cancelled_by_id IS NULL) AND (cancellation_reason IS NULL)) OR (((status)::text = 'active'::text) AND (started_at IS NOT NULL) AND (started_by_id IS NOT NULL) AND (completed_at IS NULL) AND (completed_by_id IS NULL) AND (cancelled_at IS NULL) AND (cancelled_by_id IS NULL) AND (cancellation_reason IS NULL)) OR (((status)::text = 'completed'::text) AND (started_at IS NOT NULL) AND (started_by_id IS NOT NULL) AND (completed_at IS NOT NULL) AND (completed_by_id IS NOT NULL) AND (cancelled_at IS NULL) AND (cancelled_by_id IS NULL) AND (cancellation_reason IS NULL)) OR (((status)::text = 'cancelled'::text) AND (started_at IS NULL) AND (started_by_id IS NULL) AND (completed_at IS NULL) AND (completed_by_id IS NULL) AND (cancelled_at IS NOT NULL) AND (cancelled_by_id IS NOT NULL) AND (cancellation_reason IS NOT NULL) AND (length(TRIM(BOTH FROM cancellation_reason)) > 0)))),
    CONSTRAINT rotation_schedules_valid_status CHECK (((status)::text = ANY ((ARRAY['preparing'::character varying, 'active'::character varying, 'completed'::character varying, 'cancelled'::character varying])::text[])))
);


--
-- Name: rotation_schedules_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rotation_schedules_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rotation_schedules_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rotation_schedules_id_seq OWNED BY public.rotation_schedules.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessions (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    ip_address character varying,
    user_agent character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    token_digest character varying NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL
);


--
-- Name: sessions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sessions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sessions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sessions_id_seq OWNED BY public.sessions.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    email_address character varying NOT NULL,
    password_digest character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: cycles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cycles ALTER COLUMN id SET DEFAULT nextval('public.cycles_id_seq'::regclass);


--
-- Name: fines id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fines ALTER COLUMN id SET DEFAULT nextval('public.fines_id_seq'::regclass);


--
-- Name: leadership_appointments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leadership_appointments ALTER COLUMN id SET DEFAULT nextval('public.leadership_appointments_id_seq'::regclass);


--
-- Name: member_credit_transactions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_credit_transactions ALTER COLUMN id SET DEFAULT nextval('public.member_credit_transactions_id_seq'::regclass);


--
-- Name: members id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.members ALTER COLUMN id SET DEFAULT nextval('public.members_id_seq'::regclass);


--
-- Name: membership_applications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.membership_applications ALTER COLUMN id SET DEFAULT nextval('public.membership_applications_id_seq'::regclass);


--
-- Name: monthly_contributions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.monthly_contributions ALTER COLUMN id SET DEFAULT nextval('public.monthly_contributions_id_seq'::regclass);


--
-- Name: payment_allocations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_allocations ALTER COLUMN id SET DEFAULT nextval('public.payment_allocations_id_seq'::regclass);


--
-- Name: payment_distributions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_distributions ALTER COLUMN id SET DEFAULT nextval('public.payment_distributions_id_seq'::regclass);


--
-- Name: payments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments ALTER COLUMN id SET DEFAULT nextval('public.payments_id_seq'::regclass);


--
-- Name: rotation_schedules id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rotation_schedules ALTER COLUMN id SET DEFAULT nextval('public.rotation_schedules_id_seq'::regclass);


--
-- Name: sessions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions ALTER COLUMN id SET DEFAULT nextval('public.sessions_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: cycles cycles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cycles
    ADD CONSTRAINT cycles_pkey PRIMARY KEY (id);


--
-- Name: fines fines_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fines
    ADD CONSTRAINT fines_pkey PRIMARY KEY (id);


--
-- Name: leadership_appointments leadership_appointments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leadership_appointments
    ADD CONSTRAINT leadership_appointments_pkey PRIMARY KEY (id);


--
-- Name: member_credit_transactions member_credit_transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_credit_transactions
    ADD CONSTRAINT member_credit_transactions_pkey PRIMARY KEY (id);


--
-- Name: members members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.members
    ADD CONSTRAINT members_pkey PRIMARY KEY (id);


--
-- Name: membership_applications membership_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.membership_applications
    ADD CONSTRAINT membership_applications_pkey PRIMARY KEY (id);


--
-- Name: monthly_contributions monthly_contributions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.monthly_contributions
    ADD CONSTRAINT monthly_contributions_pkey PRIMARY KEY (id);


--
-- Name: payment_allocations payment_allocations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_allocations
    ADD CONSTRAINT payment_allocations_pkey PRIMARY KEY (id);


--
-- Name: payment_distributions payment_distributions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_distributions
    ADD CONSTRAINT payment_distributions_pkey PRIMARY KEY (id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: rotation_schedules rotation_schedules_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rotation_schedules
    ADD CONSTRAINT rotation_schedules_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: idx_on_member_id_transaction_date_49c24036cd; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_on_member_id_transaction_date_49c24036cd ON public.member_credit_transactions USING btree (member_id, transaction_date);


--
-- Name: idx_unique_payment_credit_member; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_unique_payment_credit_member ON public.member_credit_transactions USING btree (payment_id, member_id) WHERE ((transaction_type)::text = 'credit'::text);


--
-- Name: index_active_appointment_per_member; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_appointment_per_member ON public.leadership_appointments USING btree (member_id) WHERE (end_date IS NULL);


--
-- Name: index_active_appointment_per_position; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_appointment_per_position ON public.leadership_appointments USING btree ("position") WHERE (end_date IS NULL);


--
-- Name: index_active_membership_applications_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_membership_applications_on_email ON public.membership_applications USING btree (email_address) WHERE ((status)::text = ANY ((ARRAY['pending'::character varying, 'approved'::character varying])::text[]));


--
-- Name: index_cycles_on_cycle_number; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_cycles_on_cycle_number ON public.cycles USING btree (cycle_number);


--
-- Name: index_cycles_on_dispatch_due_on; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_cycles_on_dispatch_due_on ON public.cycles USING btree (dispatch_due_on);


--
-- Name: index_fines_on_contribution_and_assessment_date; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_fines_on_contribution_and_assessment_date ON public.fines USING btree (monthly_contribution_id, assessed_on);


--
-- Name: index_fines_on_member_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_fines_on_member_id ON public.fines USING btree (member_id);


--
-- Name: index_fines_on_monthly_contribution_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_fines_on_monthly_contribution_id ON public.fines USING btree (monthly_contribution_id);


--
-- Name: index_leadership_appointments_on_member_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_leadership_appointments_on_member_id ON public.leadership_appointments USING btree (member_id);


--
-- Name: index_member_credit_transactions_on_fine_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_member_credit_transactions_on_fine_id ON public.member_credit_transactions USING btree (fine_id);


--
-- Name: index_member_credit_transactions_on_member_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_member_credit_transactions_on_member_id ON public.member_credit_transactions USING btree (member_id);


--
-- Name: index_member_credit_transactions_on_monthly_contribution_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_member_credit_transactions_on_monthly_contribution_id ON public.member_credit_transactions USING btree (monthly_contribution_id);


--
-- Name: index_member_credit_transactions_on_payment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_member_credit_transactions_on_payment_id ON public.member_credit_transactions USING btree (payment_id);


--
-- Name: index_members_on_membership_number; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_members_on_membership_number ON public.members USING btree (membership_number);


--
-- Name: index_members_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_members_on_user_id ON public.members USING btree (user_id);


--
-- Name: index_membership_applications_on_activated_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_membership_applications_on_activated_user_id ON public.membership_applications USING btree (activated_user_id);


--
-- Name: index_membership_applications_on_activation_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_membership_applications_on_activation_token_digest ON public.membership_applications USING btree (activation_token_digest);


--
-- Name: index_membership_applications_on_email_address; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_membership_applications_on_email_address ON public.membership_applications USING btree (email_address);


--
-- Name: index_membership_applications_on_reviewed_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_membership_applications_on_reviewed_by_id ON public.membership_applications USING btree (reviewed_by_id);


--
-- Name: index_monthly_contributions_on_member_and_month; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_monthly_contributions_on_member_and_month ON public.monthly_contributions USING btree (member_id, contribution_month);


--
-- Name: index_monthly_contributions_on_member_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_monthly_contributions_on_member_id ON public.monthly_contributions USING btree (member_id);


--
-- Name: index_one_active_rotation; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_one_active_rotation ON public.rotation_schedules USING btree (status) WHERE ((status)::text = 'active'::text);


--
-- Name: index_one_preparing_rotation; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_one_preparing_rotation ON public.rotation_schedules USING btree (status) WHERE ((status)::text = 'preparing'::text);


--
-- Name: index_payment_allocations_on_allocatable; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payment_allocations_on_allocatable ON public.payment_allocations USING btree (allocatable_type, allocatable_id);


--
-- Name: index_payment_allocations_on_payment_distribution_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payment_allocations_on_payment_distribution_id ON public.payment_allocations USING btree (payment_distribution_id);


--
-- Name: index_payment_allocations_on_payment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payment_allocations_on_payment_id ON public.payment_allocations USING btree (payment_id);


--
-- Name: index_payment_distributions_on_member_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payment_distributions_on_member_id ON public.payment_distributions USING btree (member_id);


--
-- Name: index_payment_distributions_on_payment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payment_distributions_on_payment_id ON public.payment_distributions USING btree (payment_id);


--
-- Name: index_payment_distributions_on_payment_id_and_member_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_payment_distributions_on_payment_id_and_member_id ON public.payment_distributions USING btree (payment_id, member_id);


--
-- Name: index_payments_on_member_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_member_id ON public.payments USING btree (member_id);


--
-- Name: index_payments_on_member_id_and_payment_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_member_id_and_payment_date ON public.payments USING btree (member_id, payment_date);


--
-- Name: index_payments_on_reference_number; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_payments_on_reference_number ON public.payments USING btree (reference_number) WHERE (reference_number IS NOT NULL);


--
-- Name: index_payments_on_reviewed_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_reviewed_by_id ON public.payments USING btree (reviewed_by_id);


--
-- Name: index_payments_on_verified_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_verified_by_id ON public.payments USING btree (verified_by_id);


--
-- Name: index_rotation_schedules_on_cancelled_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_rotation_schedules_on_cancelled_by_id ON public.rotation_schedules USING btree (cancelled_by_id);


--
-- Name: index_rotation_schedules_on_completed_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_rotation_schedules_on_completed_by_id ON public.rotation_schedules USING btree (completed_by_id);


--
-- Name: index_rotation_schedules_on_started_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_rotation_schedules_on_started_by_id ON public.rotation_schedules USING btree (started_by_id);


--
-- Name: index_sessions_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_sessions_on_token_digest ON public.sessions USING btree (token_digest);


--
-- Name: index_sessions_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sessions_on_user_id ON public.sessions USING btree (user_id);


--
-- Name: index_users_on_email_address; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_email_address ON public.users USING btree (email_address);


--
-- Name: payment_allocations fk_rails_0156fce27e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_allocations
    ADD CONSTRAINT fk_rails_0156fce27e FOREIGN KEY (payment_distribution_id) REFERENCES public.payment_distributions(id);


--
-- Name: member_credit_transactions fk_rails_05107603c4; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_credit_transactions
    ADD CONSTRAINT fk_rails_05107603c4 FOREIGN KEY (monthly_contribution_id) REFERENCES public.monthly_contributions(id);


--
-- Name: rotation_schedules fk_rails_1feba3fb7a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rotation_schedules
    ADD CONSTRAINT fk_rails_1feba3fb7a FOREIGN KEY (cancelled_by_id) REFERENCES public.members(id);


--
-- Name: membership_applications fk_rails_23ea543742; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.membership_applications
    ADD CONSTRAINT fk_rails_23ea543742 FOREIGN KEY (reviewed_by_id) REFERENCES public.members(id);


--
-- Name: member_credit_transactions fk_rails_24dfd88ff3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_credit_transactions
    ADD CONSTRAINT fk_rails_24dfd88ff3 FOREIGN KEY (payment_id) REFERENCES public.payments(id);


--
-- Name: rotation_schedules fk_rails_272816541e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rotation_schedules
    ADD CONSTRAINT fk_rails_272816541e FOREIGN KEY (completed_by_id) REFERENCES public.members(id);


--
-- Name: members fk_rails_2e88fb7ce9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.members
    ADD CONSTRAINT fk_rails_2e88fb7ce9 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: membership_applications fk_rails_48b1fa7818; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.membership_applications
    ADD CONSTRAINT fk_rails_48b1fa7818 FOREIGN KEY (activated_user_id) REFERENCES public.users(id);


--
-- Name: payment_distributions fk_rails_48edaab919; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_distributions
    ADD CONSTRAINT fk_rails_48edaab919 FOREIGN KEY (member_id) REFERENCES public.members(id);


--
-- Name: payment_distributions fk_rails_4f0a6ec4e9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_distributions
    ADD CONSTRAINT fk_rails_4f0a6ec4e9 FOREIGN KEY (payment_id) REFERENCES public.payments(id);


--
-- Name: member_credit_transactions fk_rails_551e916490; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_credit_transactions
    ADD CONSTRAINT fk_rails_551e916490 FOREIGN KEY (fine_id) REFERENCES public.fines(id);


--
-- Name: payments fk_rails_5592a2ec67; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_rails_5592a2ec67 FOREIGN KEY (verified_by_id) REFERENCES public.members(id);


--
-- Name: payments fk_rails_62ad657a97; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_rails_62ad657a97 FOREIGN KEY (member_id) REFERENCES public.members(id);


--
-- Name: rotation_schedules fk_rails_64e636c649; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rotation_schedules
    ADD CONSTRAINT fk_rails_64e636c649 FOREIGN KEY (started_by_id) REFERENCES public.members(id);


--
-- Name: monthly_contributions fk_rails_67d0694745; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.monthly_contributions
    ADD CONSTRAINT fk_rails_67d0694745 FOREIGN KEY (member_id) REFERENCES public.members(id);


--
-- Name: sessions fk_rails_758836b4f0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_rails_758836b4f0 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: fines fk_rails_83c301b61c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fines
    ADD CONSTRAINT fk_rails_83c301b61c FOREIGN KEY (monthly_contribution_id) REFERENCES public.monthly_contributions(id);


--
-- Name: member_credit_transactions fk_rails_8a968e8af5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_credit_transactions
    ADD CONSTRAINT fk_rails_8a968e8af5 FOREIGN KEY (member_id) REFERENCES public.members(id);


--
-- Name: payments fk_rails_957c1933c4; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_rails_957c1933c4 FOREIGN KEY (reviewed_by_id) REFERENCES public.members(id);


--
-- Name: fines fk_rails_a14f0ff0b8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fines
    ADD CONSTRAINT fk_rails_a14f0ff0b8 FOREIGN KEY (member_id) REFERENCES public.members(id);


--
-- Name: leadership_appointments fk_rails_ae58984efe; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leadership_appointments
    ADD CONSTRAINT fk_rails_ae58984efe FOREIGN KEY (member_id) REFERENCES public.members(id);


--
-- Name: payment_allocations fk_rails_f28de73578; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_allocations
    ADD CONSTRAINT fk_rails_f28de73578 FOREIGN KEY (payment_id) REFERENCES public.payments(id);


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261218081046'),
('20261216061522'),
('20261210083905'),
('20261207133054'),
('20261207065500'),
('20261204110749'),
('20261204103045'),
('20261204101624'),
('20261204074201'),
('20261203140635'),
('20261203125434'),
('20261203110356'),
('20261203104010'),
('20261203102244'),
('20261202235508'),
('20261202234926'),
('20261202234749'),
('20261202232028'),
('20261202205327'),
('20261202192600'),
('20261202190549'),
('20261202185555'),
('20261202185554');

