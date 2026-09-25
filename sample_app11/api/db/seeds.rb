# frozen_string_literal: true

require_relative '../app'
module SampleApp11
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    COMPANIES = [
      ['Northstar Labs', 'northstar@rolecraft.test', 'company-northstar', 'Zurich, Switzerland', '11–50 people',
       'We build thoughtful software for teams doing meaningful work. Small teams, clear ownership, and room to explore. Fictional demo company.'],
      ['Form Studio', 'form@rolecraft.test', 'company-form', 'Berlin, Germany', '11–50 people',
       'An independent digital product studio connecting careful design with useful technology. Fictional demo company.'],
      ['Canopy Systems', 'canopy@rolecraft.test', 'company-canopy', 'Remote, Europe', '51–200 people',
       'Developer infrastructure that makes reliable systems feel simple. A distributed team with a practical approach to craft. Fictional demo company.']
    ].freeze
    JOBS = [
      ['Senior Ruby Engineer', 'backend', 'senior', 'remote', 0, %w[ruby rails postgresql], %w[redis docker], 110_000, 145_000],
      ['Product Designer', 'design', 'mid', 'hybrid', 1, %w[figma prototyping accessibility], %w[html css], 85_000, 115_000],
      ['Platform / DevOps Engineer', 'devops', 'senior', 'remote', 2, %w[kubernetes terraform linux], %w[go aws], 120_000, 155_000],
      ['Frontend Engineer', 'frontend', 'mid', 'hybrid', 0, %w[javascript typescript css], %w[accessibility testing], 95_000, 125_000],
      ['QA Automation Engineer', 'qa', 'junior', 'remote', 2, %w[playwright testing javascript], %w[python ci], 70_000, 95_000],
      ['Technical Product Manager', 'product', 'senior', 'hybrid', 1, %w[discovery roadmaps analytics], %w[sql design], 105_000, 140_000],
      ['Full-stack Developer', 'fullstack', 'mid', 'remote', 0, %w[ruby javascript sqlite], %w[design docker], 95_000, 130_000],
      ['Junior UI Designer', 'design', 'junior', 'onsite', 1, %w[figma typography layouts], %w[css animation], 65_000, 85_000],
      ['Go Backend Engineer', 'backend', 'lead', 'remote', 2, %w[go postgresql systems], %w[kubernetes rust], 135_000, 175_000]
    ].freeze

    def self.run
      return unless DB[:users].count.zero? && Job.count.zero?

      DB.transaction do
        user = ->(name, email, role, password) { DB[:users].insert(name: name, email: email, role: role, password_hash: Auth.hash_password(password), created_at: Time.now.utc) }
        user.call('Rolecraft Admin', 'admin@rolecraft.test', 'admin', 'admin112233')
        user.call('Alex Morgan', 'candidate@rolecraft.test', 'candidate', 'candidate112233')
        companies = seed_companies(user)
        seed_jobs(companies)
        seed_pending_job(companies)
      end
      puts 'Rolecraft: seeded three fictional companies, nine published roles, one pending role and local demo accounts.'
    end

    def self.seed_companies(user)
      COMPANIES.map { |record| seed_company(record, user) }
    end

    def self.seed_jobs(companies)
      jobs = JOBS
      jobs.each_with_index { |record, index| seed_job(record, index, companies) }
    end

    def self.seed_pending_job(companies)
      Job.create(title: 'Design Engineering Intern',
                 description: 'A hands-on internship exploring interface design and frontend development. This demo listing is waiting for ' \
                   'administrator review.', role: 'frontend', seniority: 'intern', remote_policy: 'hybrid', employment_type: 'internship', location: 'Berlin, Germany',
                 company_id: companies[1], salary_min: 35_000, salary_max: 45_000, currency: 'CHF', status: 'pending', expires_at: Date.today + 30)
    end

    def self.seed_company(record, user)
      name, email, logo, location, size, description = record
      owner = user.call("#{name} Hiring", email, 'employer', 'employer112233')
      DB[:companies].insert(owner_id: owner, name: name, logo: logo, location: location, size: size, description: description, website: '')
    end

    def self.seed_job(record, index, companies)
      title, role, seniority, remote, company_index, required, preferred, min, max = record
      company = DB[:companies][id: companies[company_index]]
      description = job_description(company, title)
      job = Job.create(title: title, description: description, role: role, seniority: seniority, remote_policy: remote, employment_type: 'full-time',
                       location: company[:location], company_id: company[:id], salary_min: min, salary_max: max, currency: 'CHF', status: 'published',
                       expires_at: Date.today + 45, created_at: Time.now.utc - index * 3600)
      { required => 'required', preferred => 'preferred' }.each do |names, importance|
        names.each do |name|
          skill = DB[:skills].where(name: name).get(:id) || DB[:skills].insert(name: name)
          DB[:job_skills].insert(job_id: job.id, skill_id: skill, importance: importance)
        end
      end
    end

    def self.job_description(company, title)
      "Build work you can be proud of.\n\nAt #{company[:name]}, we value considered decisions, generous collaboration, and clear " \
        "communication. We are looking for a #{title.downcase} to help shape our next chapter.\n\nWhat you will do\n• Own useful work from the first conversation through " \
        "delivery.\n• Collaborate with designers, engineers, and product partners.\n• Improve the quality and clarity " \
        "of the tools we build.\n\nWhat we offer\n• Clear responsibilities and time for focused work.\n• A learning " \
        "budget and an open exchange of ideas.\n• Transparent annual salary and a thoughtful hiring process.\n\nThis " \
        "is a fictional demonstration listing. No real hiring or outbound messages take place."
    end
  end
end
